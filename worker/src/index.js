// The laptop worker: keep it running during the demo (`npm start`).
// It replaces the Cloud Functions the free Spark plan cannot run.
//  - orderRequests (pending) -> orders  (placeOrder)
//  - order status changes -> FCM pushes  (onOrderWritten)
//  - paymentRequests -> Stripe test payments  (bonus B3)
import { db, messaging, projectId } from './firebase.js';
import { notifyOrder } from './notifications.js';
import { processOrderRequest } from './orders.js';
import { processPaymentRequest, sweepPendingPayments } from './payments.js';
import { PAYMENT_SWEEP_MS } from './config.js';

const inFlight = new Set();

async function handle(id) {
  if (inFlight.has(id)) return;
  inFlight.add(id);
  try {
    const result = await processOrderRequest(db, id);
    const time = new Date().toLocaleTimeString();
    if (result.orderId) console.log(`${time} order ${id} created, total ${result.totalMillimes} millimes`);
    else if (result.rejected) console.log(`${time} request ${id} rejected: ${result.rejected}${result.mealId ? ` (${result.mealId})` : ''}`);
  } catch (e) {
    console.error(`request ${id} failed:`, e);
  } finally {
    inFlight.delete(id);
  }
}

console.log(`Foodorder worker on project ${projectId}. Listening to orderRequests, orders and paymentRequests... (Ctrl+C to stop)`);

// Old pending requests found at startup are refused as "expired" by the
// validation (older than 30 s), so a backlog never turns into late orders.
db.collection('orderRequests')
  .where('status', '==', 'pending')
  .onSnapshot(
    (snap) => {
      for (const change of snap.docChanges()) {
        if (change.type === 'added') handle(change.doc.id);
      }
    },
    (err) => {
      console.error('orderRequests listener error:', err);
      process.exit(1);
    },
  );

// Pushes. Every order is seen once at startup; orders already pushed (or
// changed more than 10 minutes ago) are skipped by decideNotification.
const pushing = new Set();
db.collection('orders').onSnapshot(
  (snap) => {
    for (const change of snap.docChanges()) {
      if (change.type === 'removed') continue;
      const key = `${change.doc.id}:${change.doc.get('status')}`;
      if (pushing.has(key)) continue;
      pushing.add(key);
      notifyOrder(db, messaging, change.doc)
        .then((line) => line && console.log(`${new Date().toLocaleTimeString()} ${line}`))
        .catch((e) => console.error(`push for ${change.doc.id} failed:`, e))
        .finally(() => pushing.delete(key));
    }
  },
  (err) => {
    console.error('orders listener error:', err);
    process.exit(1);
  },
);

// Card payments (bonus B3): answer each payment request once.
const paying = new Set();
const log = (line) => line && console.log(`${new Date().toLocaleTimeString()} ${line}`);
db.collection('paymentRequests')
  .where('status', '==', 'pending')
  .onSnapshot(
    (snap) => {
      for (const change of snap.docChanges()) {
        if (change.type !== 'added' || paying.has(change.doc.id)) continue;
        paying.add(change.doc.id);
        processPaymentRequest(db, change.doc.id)
          .then(log)
          .catch(async (e) => {
            console.error(`payment request ${change.doc.id} failed:`, e.message);
            await change.doc.ref.update({ status: 'rejected', errorCode: 'stripe-error' }).catch(() => {});
          })
          .finally(() => paying.delete(change.doc.id));
      }
    },
    (err) => {
      console.error('paymentRequests listener error:', err);
      process.exit(1);
    },
  );

const sweep = () =>
  sweepPendingPayments(db)
    .then((lines) => lines.forEach(log))
    .catch((e) => console.error('payment sweep failed:', e.message));
sweep();
setInterval(sweep, PAYMENT_SWEEP_MS);
