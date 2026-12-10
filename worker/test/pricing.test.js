import { test } from 'node:test';
import assert from 'node:assert/strict';
import { buildOrderLines, mergeItems } from '../src/pricing.js';
import { validateRequest } from '../src/validate.js';

const meals = new Map([
  ['1', { name: 'A', nameFr: 'A-fr', nameAr: 'A-ar', priceMillimes: 12500, available: true }],
  ['2', { name: 'B', nameFr: 'B-fr', nameAr: 'B-ar', priceMillimes: 8000, available: true }],
  ['3', { name: 'C', priceMillimes: 9000, available: false }],
]);

const code = (c) => (e) => e.code === c;

test('total of several lines, from Firestore prices only', () => {
  const r = buildOrderLines(meals, [{ mealId: '1', qty: 2 }, { mealId: '2', qty: 1, priceMillimes: 1 }]);
  assert.equal(r.totalMillimes, 2 * 12500 + 8000);
  assert.deepEqual(r.lines[0], { mealId: '1', name: 'A', nameFr: 'A-fr', nameAr: 'A-ar', unitPriceMillimes: 12500, qty: 2 });
});

test('duplicate lines are merged', () => {
  assert.deepEqual(mergeItems([{ mealId: '1', qty: 2 }, { mealId: '1', qty: 3 }]), [{ mealId: '1', qty: 5 }]);
});

test('unknown meal', () => assert.throws(() => buildOrderLines(meals, [{ mealId: '9', qty: 1 }]), code('unknown-meal')));
test('unavailable meal', () => assert.throws(() => buildOrderLines(meals, [{ mealId: '3', qty: 1 }]), code('meal-unavailable')));
test('quantity 0', () => assert.throws(() => buildOrderLines(meals, [{ mealId: '1', qty: 0 }]), code('bad-quantity')));
test('quantity 21 (also after merging)', () => {
  assert.throws(() => buildOrderLines(meals, [{ mealId: '1', qty: 21 }]), code('bad-quantity'));
  assert.throws(() => buildOrderLines(meals, [{ mealId: '1', qty: 15 }, { mealId: '1', qty: 6 }]), code('bad-quantity'));
});
test('non-integer quantity', () => assert.throws(() => buildOrderLines(meals, [{ mealId: '1', qty: 1.5 }]), code('bad-quantity')));
test('empty cart', () => {
  assert.throws(() => buildOrderLines(meals, []), code('empty-cart'));
  assert.throws(() => buildOrderLines(meals, undefined), code('empty-cart'));
});

const okReq = { address: '12 rue de Marseille, Tunis', phone: '+216 22 123 456', note: '', paymentMethod: 'cash' };
const now = 1_000_000_000_000;
const times = { createdAtMs: now - 1000, clientSentAtMs: now - 1500, nowMs: now };

test('valid request is cleaned', () => {
  assert.deepEqual(validateRequest(okReq, times), { address: okReq.address, phone: '+21622123456', note: '', paymentMethod: 'cash' });
});
test('bad fields are refused', () => {
  assert.throws(() => validateRequest({ ...okReq, address: 'short' }, times), code('bad-address'));
  assert.throws(() => validateRequest({ ...okReq, phone: '1234' }, times), code('bad-phone'));
  assert.throws(() => validateRequest({ ...okReq, note: 'x'.repeat(201) }, times), code('bad-note'));
  assert.throws(() => validateRequest({ ...okReq, paymentMethod: 'bitcoin' }, times), code('bad-payment-method'));
});
test('old or late-synced requests expire', () => {
  assert.throws(() => validateRequest(okReq, { ...times, createdAtMs: now - 31_000 }), code('expired'));
  assert.throws(() => validateRequest(okReq, { ...times, clientSentAtMs: now - 60_000 }), code('expired'));
});
