import { test } from 'node:test';
import assert from 'node:assert/strict';
import { cannotPay, paymentOutcome, toStripeAmount } from '../src/paymentRules.js';

const order = { id: 'o1', uid: 'alice', paymentMethod: 'card', paymentStatus: 'pending', totalMillimes: 33000, createdAtMs: 0 };

test('TND millimes -> EUR cents at the fixed test rate', () => {
  assert.equal(toStripeAmount(33000), 971); // 33 TND / 3.4 = 9.71 EUR
  assert.equal(toStripeAmount(8000), 235);
});

test('only the owner pays their own pending card order', () => {
  assert.equal(cannotPay(order, 'alice'), null);
  assert.equal(cannotPay(order, 'bob'), 'not-owner');
  assert.equal(cannotPay({ ...order, paymentMethod: 'cash' }, 'alice'), 'not-card');
  assert.equal(cannotPay({ ...order, paymentStatus: 'paid' }, 'alice'), 'already-paid');
  assert.equal(cannotPay({ ...order, paymentStatus: 'failed' }, 'alice'), 'not-pending');
  assert.equal(cannotPay(null, 'alice'), 'order-not-found');
});

test('succeeded intent for this order and amount -> paid', () => {
  const intent = { status: 'succeeded', amount: 971, metadata: { orderId: 'o1' } };
  assert.equal(paymentOutcome(order, intent, 1000), 'paid');
});

test('succeeded but wrong amount or other order -> failed', () => {
  assert.equal(paymentOutcome(order, { status: 'succeeded', amount: 1, metadata: { orderId: 'o1' } }, 1000), 'failed');
  assert.equal(paymentOutcome(order, { status: 'succeeded', amount: 971, metadata: { orderId: 'o2' } }, 1000), 'failed');
});

test('not paid yet: wait, then failed after 30 minutes', () => {
  const open = { status: 'requires_payment_method', amount: 971, metadata: { orderId: 'o1' } };
  assert.equal(paymentOutcome(order, open, 29 * 60_000), null);
  assert.equal(paymentOutcome(order, open, 31 * 60_000), 'failed');
  assert.equal(paymentOutcome(order, null, 31 * 60_000), 'failed');
});
