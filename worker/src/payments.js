// Replaces the createPaymentIntent / confirmPayment Cloud Functions (bonus B3).
// The app writes paymentRequests/{id} {uid, orderId, action: start|confirm};
// the worker answers on the same document.
import { FieldValue } from 'firebase-admin/firestore';
import { MAX_REQUEST_AGE_MS, STRIPE_CURRENCY } from './config.js';
import { cannotPay, paymentOutcome, toStripeAmount } from './paymentRules.js';
import { stripe as realStripe } from './stripe.js';

const orderData = (snap) => ({ id: snap.id, ...snap.data(), createdAtMs: snap.get('createdAt')?.toMillis?.() });

/// Applies the Stripe result to the order (transaction, so it happens once).
/// Returns the order's paymentStatus after the call.
export async function settleOrder(db, orderId, intent, nowMs = Date.now()) {
  const orderRef = db.collection('orders').doc(orderId);
  return db.runTransaction(async (tx) => {
    const snap = await tx.get(orderRef);
    if (!snap.exists) return 'missing';
    const order = orderData(snap);
    if (order.paymentStatus !== 'pending') return order.paymentStatus;
    const outcome = paymentOutcome(order, intent, nowMs);
    if (!outcome) return 'pending';
    const now = FieldValue.serverTimestamp();
    // updatedAt changes: the push worker now sends "order received" (paid).
    tx.update(orderRef, { paymentStatus: outcome, updatedAt: now });
    if (intent?.id) {
      tx.set(db.collection('payments').doc(intent.id), {
        orderId,
        uid: order.uid,
        amount: intent.amount ?? toStripeAmount(order.totalMillimes),
        currency: intent.currency ?? STRIPE_CURRENCY,
        totalMillimes: order.totalMillimes,
        status: intent.status ?? 'none',
        result: outcome,
        createdAt: now,
      });
    }
    return outcome;
  });
}

/// One request: "start" returns the client secret, "confirm" asks Stripe.
export async function processPaymentRequest(db, id, { stripe = realStripe, nowMs = Date.now() } = {}) {
  const ref = db.collection('paymentRequests').doc(id);
  const req = (await ref.get()).data();
  if (!req || req.status !== 'pending') return null;
  const answer = async (fields) => {
    await ref.update({ ...fields, processedAt: FieldValue.serverTimestamp() });
    return `payment ${req.action} ${req.orderId}: ${fields.status === 'done' ? fields.paymentStatus ?? 'sheet ready' : fields.errorCode}`;
  };

  if (nowMs - (req.createdAt?.toMillis?.() ?? 0) > MAX_REQUEST_AGE_MS) return answer({ status: 'rejected', errorCode: 'expired' });
  const orderRef = db.collection('orders').doc(String(req.orderId ?? ''));
  const snap = await orderRef.get();
  const order = snap.exists ? orderData(snap) : null;

  if (req.action === 'start') {
    const refused = cannotPay(order, req.uid);
    if (refused) return answer({ status: 'rejected', errorCode: refused });
    // Amount from the total stored by the worker, never from the app.
    const intent = order.paymentIntentId
      ? await stripe.retrievePaymentIntent(order.paymentIntentId)
      : await stripe.createPaymentIntent({
          amount: toStripeAmount(order.totalMillimes),
          currency: STRIPE_CURRENCY,
          orderId: order.id,
          uid: order.uid,
        });
    if (!order.paymentIntentId) await orderRef.update({ paymentIntentId: intent.id });
    return answer({ status: 'done', clientSecret: intent.client_secret, amount: intent.amount, currency: intent.currency });
  }

  if (req.action === 'confirm') {
    if (!order || order.uid !== req.uid) return answer({ status: 'rejected', errorCode: 'not-owner' });
    if (!order.paymentIntentId) return answer({ status: 'done', paymentStatus: order.paymentStatus });
    const intent = await stripe.retrievePaymentIntent(order.paymentIntentId);
    return answer({ status: 'done', paymentStatus: await settleOrder(db, order.id, intent, nowMs) });
  }
  return answer({ status: 'rejected', errorCode: 'bad-action' });
}

/// Safety net, every 2 minutes and at startup: unpaid card orders are checked
/// with Stripe (app killed right after paying), or failed after 30 minutes.
export async function sweepPendingPayments(db, { stripe = realStripe, nowMs = Date.now() } = {}) {
  const snap = await db.collection('orders').where('paymentStatus', '==', 'pending').get();
  const lines = [];
  for (const doc of snap.docs) {
    const intentId = doc.get('paymentIntentId');
    const intent = intentId ? await stripe.retrievePaymentIntent(intentId) : null;
    const result = await settleOrder(db, doc.id, intent, nowMs);
    if (result !== 'pending') lines.push(`payment sweep ${doc.id}: ${result}`);
  }
  return lines;
}
