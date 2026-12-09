// Pure decision: which push (if any) an order needs now. Tested in
// test/notify.test.js.
//
// A Cloud Function trigger gets "before" and "after"; a listener in the
// worker does not (after a restart it sees every order again). So the worker
// remembers on the order which statuses were already pushed
// (`notifiedStatuses`), and the decision only looks at the current state.
export const STALE_MS = 10 * 60_000;

/// Returns { status, send } or null.
///  - null: nothing to do (already pushed, or not visible yet: unpaid card).
///  - send=false: the change is older than 10 minutes (worker was stopped):
///    record it as handled without bothering the customer.
export function decideNotification(order, nowMs) {
  if (!order || !order.uid || !order.status) return null;
  if (order.paymentStatus !== 'none' && order.paymentStatus !== 'paid') return null;
  const done = Array.isArray(order.notifiedStatuses) ? order.notifiedStatuses : [];
  if (done.includes(order.status)) return null;
  const changedMs = order.updatedAtMs ?? order.createdAtMs;
  const send = !(Number.isFinite(changedMs) && nowMs - changedMs > STALE_MS);
  return { status: order.status, send };
}
