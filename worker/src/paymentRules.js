// Pure payment decisions (bonus B3), tested in test/payments.test.js.
import { PAYMENT_TIMEOUT_MS, TND_PER_EUR } from './config.js';

/// Order total in millimes (TND) -> amount in euro cents for Stripe.
/// 33.000 TND / 3.4 = 9.71 EUR -> 971.
export function toStripeAmount(totalMillimes) {
  return Math.round(totalMillimes / TND_PER_EUR / 10);
}

/// Why this order cannot be paid by this user now, or null if it can.
export function cannotPay(order, uid) {
  if (!order) return 'order-not-found';
  if (order.uid !== uid) return 'not-owner';
  if (order.paymentMethod !== 'card') return 'not-card';
  if (order.paymentStatus === 'paid') return 'already-paid';
  if (order.paymentStatus !== 'pending') return 'not-pending';
  return null;
}

/// What the order's paymentStatus should become, from the Stripe intent:
///  'paid'    intent succeeded for this order and this amount
///  'failed'  paid amount or order does not match, or 30 min without payment
///  null      still waiting (sheet closed, card declined: the customer can retry)
export function paymentOutcome(order, intent, nowMs) {
  if (intent?.status === 'succeeded') {
    const matches = intent.metadata?.orderId === order.id && intent.amount === toStripeAmount(order.totalMillimes);
    return matches ? 'paid' : 'failed';
  }
  if (Number.isFinite(order.createdAtMs) && nowMs - order.createdAtMs > PAYMENT_TIMEOUT_MS) return 'failed';
  return null;
}
