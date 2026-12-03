// Seeds Firestore `meals/{idMeal}` from ../seed/menu.json (design 3.26 / 3.27).
//
//   npm run seed              create missing meals; update names/category/thumb only
//   npm run seed -- --force   also overwrite price and availability
//   npm run seed -- --dry-run print the planned changes, write nothing
//
// Runs with the Admin SDK (service account), so it bypasses the security
// rules: the app itself can never create or delete meals.
import { readFileSync } from 'node:fs';
import { FieldValue } from 'firebase-admin/firestore';
import { db, projectId } from './firebase.js';

const force = process.argv.includes('--force');
const dryRun = process.argv.includes('--dry-run');
const CATEGORIES = ['Beef', 'Chicken', 'Seafood', 'Pasta', 'Dessert'];

const menu = JSON.parse(
  readFileSync(new URL('../../seed/menu.json', import.meta.url), 'utf8'),
);

// Validate before touching Firestore.
const seen = new Set();
for (const m of menu) {
  const where = `menu.json entry ${m.idMeal ?? '?'}`;
  if (!/^\d+$/.test(m.idMeal ?? '')) throw new Error(`${where}: bad idMeal`);
  if (seen.has(m.idMeal)) throw new Error(`${where}: duplicate idMeal`);
  seen.add(m.idMeal);
  for (const k of ['name', 'nameFr', 'nameAr', 'thumbUrl']) {
    if (typeof m[k] !== 'string' || !m[k].trim()) throw new Error(`${where}: missing ${k}`);
  }
  if (!CATEGORIES.includes(m.category)) throw new Error(`${where}: bad category ${m.category}`);
  if (!Number.isInteger(m.priceMillimes) || m.priceMillimes <= 0) {
    throw new Error(`${where}: priceMillimes must be a positive integer`);
  }
}

console.log(`Project ${projectId}: ${menu.length} meals${force ? ' (--force)' : ''}${dryRun ? ' (--dry-run)' : ''}`);

const refs = menu.map((m) => db.collection('meals').doc(m.idMeal));
const snaps = await db.getAll(...refs);
const batch = db.batch();
let created = 0;
let updated = 0;

menu.forEach((m, i) => {
  const descriptive = {
    name: m.name,
    nameFr: m.nameFr,
    nameAr: m.nameAr,
    category: m.category,
    thumbUrl: m.thumbUrl,
    updatedAt: FieldValue.serverTimestamp(),
  };
  if (!snaps[i].exists) {
    created++;
    console.log(`  + create ${m.idMeal} ${m.category} ${m.name} (${m.priceMillimes} millimes)`);
    batch.set(refs[i], { ...descriptive, priceMillimes: m.priceMillimes, available: true });
  } else {
    updated++;
    const extra = force ? { priceMillimes: m.priceMillimes, available: true } : {};
    console.log(`  ~ update ${m.idMeal} ${m.name}${force ? ' (price + availability reset)' : ''}`);
    batch.set(refs[i], { ...descriptive, ...extra }, { merge: true });
  }
});

if (dryRun) {
  console.log(`Dry run: ${created} to create, ${updated} to update. Nothing written.`);
} else {
  await batch.commit();
  console.log(`Done: ${created} created, ${updated} updated.`);
}
process.exit(0);
