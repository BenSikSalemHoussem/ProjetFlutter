import { test } from 'node:test';
import assert from 'node:assert/strict';
import { decideNotification, STALE_MS } from '../src/notifyDecision.js';
import { notifyText, orderNumber } from '../src/notifyText.js';

const now = 1_000_000_000_000;
const order = (extra = {}) => ({ uid: 'u1', status: 'received', paymentStatus: 'none', updatedAtMs: now - 1000, ...extra });

test('new cash order -> push "received"', () => {
  assert.deepEqual(decideNotification(order(), now), { status: 'received', send: true });
});
test('unpaid or failed card order -> nothing; paid card order -> push', () => {
  assert.equal(decideNotification(order({ paymentStatus: 'pending' }), now), null);
  assert.equal(decideNotification(order({ paymentStatus: 'failed' }), now), null);
  assert.deepEqual(decideNotification(order({ paymentStatus: 'paid' }), now), { status: 'received', send: true });
});
test('status changed -> push the new status once', () => {
  assert.deepEqual(decideNotification(order({ status: 'preparing', notifiedStatuses: ['received'] }), now), { status: 'preparing', send: true });
  assert.equal(decideNotification(order({ status: 'preparing', notifiedStatuses: ['received', 'preparing'] }), now), null);
});
test('only notifyResult / updatedAt changed -> nothing', () => {
  assert.equal(decideNotification(order({ notifiedStatuses: ['received'], notifyResult: 'x', updatedAtMs: now }), now), null);
});
test('worker restarted after a long stop -> recorded, not sent', () => {
  assert.deepEqual(decideNotification(order({ updatedAtMs: now - STALE_MS - 1 }), now), { status: 'received', send: false });
});
test('missing fields or deleted order -> nothing', () => {
  assert.equal(decideNotification(undefined, now), null);
  assert.equal(decideNotification(order({ uid: '' }), now), null);
});

test('texts in the customer language, French fallback', () => {
  assert.equal(orderNumber('OsUaTXEz9J'), 'OSUATX');
  assert.deepEqual(notifyText('en', 'preparing', 'abcdef123'), { title: 'Your order is being prepared', body: 'Order #ABCDEF is in the kitchen.' });
  assert.equal(notifyText('ar', 'delivered', 'abcdef').title, 'تم توصيل الطلب');
  assert.equal(notifyText(undefined, 'on_the_way', 'abcdef').title, 'Votre commande est en route');
  assert.throws(() => notifyText('fr', 'weird', 'abcdef'));
});
