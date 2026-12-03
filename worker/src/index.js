// The laptop worker: keep it running during the demo (`npm start`).
// It replaces the Cloud Functions the free Spark plan cannot run.
//  - orderRequests (pending) -> orders  (placeOrder)
//  - M4 adds: order changes -> FCM pushes (onOrderWritten)
import { db, projectId } from './firebase.js';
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

console.log(`Foodorder worker on project ${projectId}. Listening to orderRequests... (Ctrl+C to stop)`);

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
