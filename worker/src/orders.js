// Replaces the placeOrder Cloud Function: turns an orderRequests/{id}
// document into orders/{id} (same id), with the total computed here.
import { FieldValue } from 'firebase-admin/firestore';
import { buildOrderLines, OrderError } from './pricing.js';
import { validateRequest } from './validate.js';

/// Processes one request inside a transaction, so a request is handled once
/// even if two worker instances run by mistake.
export async function processOrderRequest(db, requestId) {
  const reqRef = db.collection('orderRequests').doc(requestId);
  const orderRef = db.collection('orders').doc(requestId);

  return db.runTransaction(async (tx) => {
    const reqSnap = await tx.get(reqRef);
    const req = reqSnap.data();
    if (!req || req.status !== 'pending') return { skipped: true };

    try {
      const fields = validateRequest(req, {
        createdAtMs: req.createdAt?.toMillis(),
        clientSentAtMs: req.clientSentAt?.toMillis(),
        nowMs: Date.now(),
      });
      const ids = [...new Set((Array.isArray(req.items) ? req.items : []).map((i) => String(i?.mealId ?? '')))].filter(Boolean);
      if (ids.length === 0) throw new OrderError('empty-cart');
      const mealSnaps = await tx.getAll(...ids.map((id) => db.collection('meals').doc(id)));
      const meals = new Map(mealSnaps.filter((s) => s.exists).map((s) => [s.id, s.data()]));
      const { lines, totalMillimes } = buildOrderLines(meals, req.items);

      const userSnap = await tx.get(db.collection('users').doc(req.uid));
      const customerName = userSnap.get('displayName') || userSnap.get('email') || '';

      const now = FieldValue.serverTimestamp();
      tx.create(orderRef, {
        uid: req.uid,
        customerName,
        items: lines,
        totalMillimes,
        ...fields,
        status: 'received',
        paymentStatus: fields.paymentMethod === 'cash' ? 'none' : 'pending',
        statusTimestamps: { received: now },
        createdAt: now,
        updatedAt: now,
      });
      tx.update(reqRef, { status: 'done', orderId: requestId, totalMillimes, processedAt: now });
      return { orderId: requestId, totalMillimes };
    } catch (e) {
      if (!(e instanceof OrderError)) throw e;
      tx.update(reqRef, {
        status: 'rejected',
        errorCode: e.code,
        errorMealId: e.mealId,
        processedAt: FieldValue.serverTimestamp(),
      });
      return { rejected: e.code, mealId: e.mealId };
    }
  });
}
