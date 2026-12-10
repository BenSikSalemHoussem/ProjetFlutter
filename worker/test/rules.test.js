// Security rules tests, run on the Firestore emulator only:
//   npm run test:rules
import { readFileSync } from 'node:fs';
import { after, before, beforeEach, describe, test } from 'node:test';
import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from '@firebase/rules-unit-testing';
import {
  addDoc, collection, deleteDoc, doc, getDoc, getDocs, query, serverTimestamp,
  setDoc, Timestamp, updateDoc, where,
} from 'firebase/firestore';

let env;
const order = {
  uid: 'alice', customerName: 'Alice', items: [{ mealId: 'm1', name: 'A', unitPriceMillimes: 10000, qty: 1 }],
  totalMillimes: 10000, address: '12 rue de Marseille', phone: '22123456', note: '', paymentMethod: 'cash',
  status: 'received', paymentStatus: 'none', statusTimestamps: { received: 1 }, createdAt: 1, updatedAt: 1,
};
const meal = { name: 'A', nameFr: 'A', nameAr: 'A', category: 'Beef', thumbUrl: 'x', priceMillimes: 10000, available: true };

before(async () => {
  env = await initializeTestEnvironment({
    projectId: 'demo-foodorder',
    firestore: { rules: readFileSync(new URL('../../firestore.rules', import.meta.url), 'utf8') },
  });
});
after(() => env.cleanup());
beforeEach(async () => {
  await env.clearFirestore();
  await env.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    await setDoc(doc(db, 'users/alice'), { displayName: 'Alice', email: 'a@x.test' });
    await setDoc(doc(db, 'users/bob'), { displayName: 'Bob', email: 'b@x.test' });
    await setDoc(doc(db, 'users/admin'), { displayName: 'Admin', email: 'ad@x.test', role: 'admin' });
    await setDoc(doc(db, 'meals/m1'), meal);
    await setDoc(doc(db, 'orders/o1'), order);
    await setDoc(doc(db, 'orderRequests/r1'), { uid: 'alice', status: 'pending' });
    await setDoc(doc(db, 'aiRequests/q1'), { uid: 'alice', text: 'x', locale: 'fr', status: 'done' });
  });
});

const as = (uid) => env.authenticatedContext(uid).firestore();
const anon = () => env.unauthenticatedContext().firestore();
const request = (uid, extra = {}) => ({
  uid, items: [{ mealId: 'm1', qty: 2 }], address: '12 rue de Marseille', phone: '22123456', note: '',
  paymentMethod: 'cash', status: 'pending', createdAt: serverTimestamp(), clientSentAt: Timestamp.now(), ...extra,
});

describe('users', () => {
  test('owner reads and updates their profile', async () => {
    await assertSucceeds(getDoc(doc(as('alice'), 'users/alice')));
    await assertSucceeds(updateDoc(doc(as('alice'), 'users/alice'), { phone: '22123456' }));
  });
  test('a customer cannot read another profile', () => assertFails(getDoc(doc(as('alice'), 'users/bob'))));
  test('creating a user doc with role admin is rejected', () =>
    assertFails(setDoc(doc(as('carol'), 'users/carol'), { displayName: 'C', role: 'admin' })));
  test('a customer cannot set their own role', () =>
    assertFails(updateDoc(doc(as('alice'), 'users/alice'), { role: 'admin' })));
  test("another user's fcmTokens are private", async () => {
    await assertSucceeds(setDoc(doc(as('alice'), 'users/alice/fcmTokens/t1'), { platform: 'android' }));
    await assertFails(setDoc(doc(as('bob'), 'users/alice/fcmTokens/t2'), { platform: 'android' }));
  });
});

describe('meals', () => {
  test('signed-in users read, anonymous users do not', async () => {
    await assertSucceeds(getDoc(doc(as('alice'), 'meals/m1')));
    await assertFails(getDoc(doc(anon(), 'meals/m1')));
  });
  test('a customer cannot update a meal', () => assertFails(updateDoc(doc(as('alice'), 'meals/m1'), { priceMillimes: 1 })));
  test('admin updates price and availability, not the name', async () => {
    await assertSucceeds(updateDoc(doc(as('admin'), 'meals/m1'), { priceMillimes: 12000, available: false }));
    await assertFails(updateDoc(doc(as('admin'), 'meals/m1'), { name: 'Hacked' }));
    await assertFails(updateDoc(doc(as('admin'), 'meals/m1'), { priceMillimes: 0 }));
  });
  test('nobody creates or deletes meals', async () => {
    await assertFails(setDoc(doc(as('admin'), 'meals/m2'), meal));
    await assertFails(deleteDoc(doc(as('admin'), 'meals/m1')));
  });
});

describe('orderRequests', () => {
  test('a customer creates their own pending request', () =>
    assertSucceeds(addDoc(collection(as('alice'), 'orderRequests'), request('alice'))));
  test('cannot create a request for someone else', () =>
    assertFails(addDoc(collection(as('alice'), 'orderRequests'), request('bob'))));
  test('cannot send a price, a total or a status other than pending', async () => {
    await assertFails(addDoc(collection(as('alice'), 'orderRequests'), request('alice', { totalMillimes: 1 })));
    await assertFails(addDoc(collection(as('alice'), 'orderRequests'), request('alice', { status: 'done' })));
  });
  test('cannot fake the creation time or send an empty cart', async () => {
    await assertFails(addDoc(collection(as('alice'), 'orderRequests'), request('alice', { createdAt: Timestamp.fromMillis(0) })));
    await assertFails(addDoc(collection(as('alice'), 'orderRequests'), request('alice', { items: [] })));
  });
  test('owner reads it, others do not; nobody changes it', async () => {
    await assertSucceeds(getDoc(doc(as('alice'), 'orderRequests/r1')));
    await assertFails(getDoc(doc(as('bob'), 'orderRequests/r1')));
    await assertFails(updateDoc(doc(as('alice'), 'orderRequests/r1'), { status: 'done' }));
  });
});

describe('orders', () => {
  test('a customer cannot create an order', () => assertFails(setDoc(doc(as('alice'), 'orders/o2'), order)));
  test('owner reads their order and lists their orders', async () => {
    await assertSucceeds(getDoc(doc(as('alice'), 'orders/o1')));
    await assertSucceeds(getDocs(query(collection(as('alice'), 'orders'), where('uid', '==', 'alice'))));
  });
  test("a customer cannot read another customer's order or list all orders", async () => {
    await assertFails(getDoc(doc(as('bob'), 'orders/o1')));
    await assertFails(getDocs(collection(as('bob'), 'orders')));
  });
  test('a customer cannot edit their own order', () =>
    assertFails(updateDoc(doc(as('alice'), 'orders/o1'), { status: 'delivered' })));
  test('admin reads all orders', () => assertSucceeds(getDocs(collection(as('admin'), 'orders'))));
  test('admin advances one step', () =>
    assertSucceeds(updateDoc(doc(as('admin'), 'orders/o1'), { status: 'preparing', 'statusTimestamps.preparing': serverTimestamp(), updatedAt: serverTimestamp() })));
  test('admin cannot skip a step or go back', async () => {
    await assertFails(updateDoc(doc(as('admin'), 'orders/o1'), { status: 'on_the_way', 'statusTimestamps.on_the_way': serverTimestamp() }));
    await assertFails(updateDoc(doc(as('admin'), 'orders/o1'), { status: 'received' }));
  });
  test('admin cannot change other fields', async () => {
    await assertFails(updateDoc(doc(as('admin'), 'orders/o1'), { totalMillimes: 1 }));
    await assertFails(updateDoc(doc(as('admin'), 'orders/o1'), { status: 'preparing', paymentStatus: 'paid', 'statusTimestamps.preparing': serverTimestamp() }));
  });
  test('admin cannot advance past delivered', async () => {
    await env.withSecurityRulesDisabled((ctx) => updateDoc(doc(ctx.firestore(), 'orders/o1'), { status: 'delivered' }));
    await assertFails(updateDoc(doc(as('admin'), 'orders/o1'), { status: 'received', 'statusTimestamps.received': serverTimestamp() }));
  });
  test('nobody deletes an order', () => assertFails(deleteDoc(doc(as('admin'), 'orders/o1'))));
});

describe('aiRequests (bonus B2)', () => {
  const ask = (uid, extra = {}) => ({ uid, text: 'quelque chose de piquant', locale: 'fr', status: 'pending', createdAt: serverTimestamp(), ...extra });
  test('a customer asks a question', () => assertSucceeds(addDoc(collection(as('alice'), 'aiRequests'), ask('alice'))));
  test('not for someone else, not already answered, no extra field', async () => {
    await assertFails(addDoc(collection(as('alice'), 'aiRequests'), ask('bob')));
    await assertFails(addDoc(collection(as('alice'), 'aiRequests'), ask('alice', { status: 'done' })));
    await assertFails(addDoc(collection(as('alice'), 'aiRequests'), ask('alice', { suggestions: [] })));
  });
  test('text 1-300 characters, locale fr/en/ar', async () => {
    await assertFails(addDoc(collection(as('alice'), 'aiRequests'), ask('alice', { text: '' })));
    await assertFails(addDoc(collection(as('alice'), 'aiRequests'), ask('alice', { text: 'x'.repeat(301) })));
    await assertFails(addDoc(collection(as('alice'), 'aiRequests'), ask('alice', { locale: 'de' })));
  });
  test('owner reads the answer, others do not; nobody changes it', async () => {
    await assertSucceeds(getDoc(doc(as('alice'), 'aiRequests/q1')));
    await assertFails(getDoc(doc(as('bob'), 'aiRequests/q1')));
    await assertFails(updateDoc(doc(as('alice'), 'aiRequests/q1'), { status: 'pending' }));
  });
});

describe('payments and everything else', () => {
  test('nobody writes payments', () => assertFails(setDoc(doc(as('alice'), 'payments/p1'), { uid: 'alice' })));
  test('unknown collections are denied', () => assertFails(setDoc(doc(as('admin'), 'aiUsage/alice'), { count: 0 })));
});
