// M0 check: the worker can write/read Firestore and send an FCM push.
//
// Usage:
//   npm run check                 -> Firestore round trip only
//   npm run check -- <fcmToken>   -> also sends a test push to that device
import { FieldValue } from 'firebase-admin/firestore';
import { db, messaging, projectId } from './firebase.js';

const token = process.argv[2];

const ref = db.collection('_health').doc('worker');
await ref.set({ lastCheck: FieldValue.serverTimestamp(), from: 'laptop worker' });
const snap = await ref.get();
console.log(`Firestore OK (${projectId}): _health/worker =`, snap.get('lastCheck').toDate().toISOString());

if (token) {
  const id = await messaging.send({
    token,
    notification: { title: 'Foodorder', body: 'Test push from the laptop worker' },
    data: { route: '/orders', orderId: 'test' },
    android: { priority: 'high', notification: { channelId: 'orders_channel' } },
  });
  console.log('FCM OK, message id:', id);
} else {
  console.log('No FCM token given: push skipped.');
}
