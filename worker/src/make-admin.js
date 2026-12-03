// Grants (or removes) the admin role. The app can never do this itself:
// the rules refuse any client write to users/{uid}.role.
//   npm run make-admin -- <email>                 grant admin to an existing account
//   npm run make-admin -- <email> --create <name>  create a demo account first (prints its password)
//   npm run make-admin -- <email> --revoke        back to customer
import { randomBytes } from 'node:crypto';
import { getAuth } from 'firebase-admin/auth';
import { FieldValue } from 'firebase-admin/firestore';
import { app, db } from './firebase.js';

const [email, flag, name] = process.argv.slice(2);
if (!email) {
  console.error('usage: npm run make-admin -- <email> [--create <name> | --revoke]');
  process.exit(1);
}
const auth = getAuth(app);

let user;
if (flag === '--create') {
  const password = `Admin${randomBytes(5).toString('hex')}9`;
  user = await auth.createUser({ email, password, displayName: name || 'Admin', emailVerified: true });
  await db.collection('users').doc(user.uid).set({
    displayName: user.displayName, email, locale: 'fr', createdAt: FieldValue.serverTimestamp(),
  }, { merge: true });
  console.log(`Created ${email} with password: ${password}`);
} else {
  user = await auth.getUserByEmail(email);
}

const revoke = flag === '--revoke';
await db.collection('users').doc(user.uid).set(
  { role: revoke ? FieldValue.delete() : 'admin' },
  { merge: true },
);
console.log(`${email} (${user.uid}) is now ${revoke ? 'a customer' : 'an admin'}.`);
process.exit(0);
