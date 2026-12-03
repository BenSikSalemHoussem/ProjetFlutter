// Dev helper until the admin screen exists (M3):
//   npm run set-available -- <mealId> <true|false>
import { FieldValue } from 'firebase-admin/firestore';
import { db } from './firebase.js';

const [id, value] = process.argv.slice(2);
if (!id || !['true', 'false'].includes(value)) {
  console.error('usage: npm run set-available -- <mealId> <true|false>');
  process.exit(1);
}
const ref = db.collection('meals').doc(id);
if (!(await ref.get()).exists) {
  console.error(`meals/${id} does not exist`);
  process.exit(1);
}
await ref.update({ available: value === 'true', updatedAt: FieldValue.serverTimestamp() });
console.log(`meals/${id}.available = ${value}`);
process.exit(0);
