// Shared Admin SDK setup for every worker script.
//
// The service-account key gives full admin access to the Firebase project, so
// it stays on the laptop: worker/service-account.json is git-ignored.
import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { initializeApp, cert } from 'firebase-admin/app';
import { getFirestore } from 'firebase-admin/firestore';
import { getMessaging } from 'firebase-admin/messaging';

const keyPath = fileURLToPath(new URL('../service-account.json', import.meta.url));
const serviceAccount = JSON.parse(readFileSync(keyPath, 'utf8'));

export const app = initializeApp({ credential: cert(serviceAccount) });
export const db = getFirestore(app);
export const messaging = getMessaging(app);
export const projectId = serviceAccount.project_id;
