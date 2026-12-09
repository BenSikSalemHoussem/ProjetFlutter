// Replaces the onOrderWritten Cloud Function: pushes order status changes
// to the customer's devices (FCM), in the customer's language.
import { FieldValue } from 'firebase-admin/firestore';
import { decideNotification } from './notifyDecision.js';
import { notifyText } from './notifyText.js';
import { NOTIFICATION_CHANNEL } from './config.js';

const DEAD_TOKEN = new Set([
  'messaging/registration-token-not-registered',
  'messaging/invalid-registration-token',
]);

/// Handles one order snapshot. Returns a short log line, or null.
export async function notifyOrder(db, messaging, snap) {
  const data = snap.data();
  const decision = decideNotification(
    {
      ...data,
      updatedAtMs: data?.updatedAt?.toMillis?.(),
      createdAtMs: data?.createdAt?.toMillis?.(),
    },
    Date.now(),
  );
  if (!decision) return null;
  const orderId = snap.id;
  const { status } = decision;

  let result = 'skipped (stale)';
  if (decision.send) {
    const userRef = db.collection('users').doc(data.uid);
    const [user, tokensSnap] = await Promise.all([userRef.get(), userRef.collection('fcmTokens').get()]);
    const tokens = tokensSnap.docs.map((d) => d.id);
    if (tokens.length === 0) {
      result = 'no device';
    } else {
      const { title, body } = notifyText(user.get('locale'), status, orderId);
      const response = await messaging.sendEachForMulticast({
        tokens,
        notification: { title, body },
        // FCM data values must be strings. The app routes the tap with them.
        data: { type: 'order_status', orderId, status, uid: data.uid },
        android: {
          priority: 'high',
          // Same tag per order: a new status replaces the previous one in the tray.
          notification: { channelId: NOTIFICATION_CHANNEL, tag: orderId },
        },
      });
      // Forget tokens of uninstalled apps.
      await Promise.all(
        response.responses.map((r, i) =>
          !r.success && DEAD_TOKEN.has(r.error?.code)
            ? userRef.collection('fcmTokens').doc(tokens[i]).delete()
            : null,
        ),
      );
      result = `sent ${response.successCount}/${tokens.length}`;
    }
  }

  // Not watched by the rules (Admin SDK) and ignored by the decision once
  // the status is in the list, so this write does not trigger a new push.
  await snap.ref.update({
    notifiedStatuses: FieldValue.arrayUnion(status),
    notifyResult: `${status}: ${result}`,
  });
  return `order ${orderId} ${status}: ${result}`;
}
