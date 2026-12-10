// The laptop worker: keep it running during the demo (`npm start`).
// It replaces the Cloud Functions the free Spark plan cannot run.
//  - orderRequests (pending) -> orders  (placeOrder)
//  - order status changes -> FCM pushes  (onOrderWritten)
//  - aiRequests (pending) -> Gemini suggestions  (aiSuggest, bonus B2)
import { db, messaging, projectId } from './firebase.js';
import { processAiRequest } from './ai.js';
import { notifyOrder } from './notifications.js';
import { processOrderRequest } from './orders.js';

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

console.log(`Foodorder worker on project ${projectId}. Listening to orderRequests, orders and aiRequests... (Ctrl+C to stop)`);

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

// AI assistant (bonus B2): answer each pending question once.
const asking = new Set();
db.collection('aiRequests')
  .where('status', '==', 'pending')
  .onSnapshot(
    (snap) => {
      for (const change of snap.docChanges()) {
        if (change.type !== 'added' || asking.has(change.doc.id)) continue;
        asking.add(change.doc.id);
        processAiRequest(db, change.doc.id)
          .then((line) => line && console.log(`${new Date().toLocaleTimeString()} ${line}`))
          .catch((e) => console.error(`ai request ${change.doc.id} failed:`, e))
          .finally(() => asking.delete(change.doc.id));
      }
    },
    (err) => {
      console.error('aiRequests listener error:', err);
      process.exit(1);
    },
  );
