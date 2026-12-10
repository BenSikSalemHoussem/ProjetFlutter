// Replaces the aiSuggest Cloud Function: answers aiRequests/{id}.
import { FieldValue } from 'firebase-admin/firestore';
import { AI_LOCALES, AI_PER_HOUR, AI_TEXT_MAX, AI_TIMEOUT_MS, MAX_REQUEST_AGE_MS } from './config.js';
import { menuForPrompt, RESPONSE_SCHEMA, systemPrompt } from './aiPrompt.js';
import { filterSuggestions, keywordMatch } from './aiSuggest.js';

const MODEL = process.env.GEMINI_MODEL ?? 'gemini-flash-lite-latest';

/// One Gemini call with JSON output. Throws on HTTP error, timeout or bad JSON.
export async function askGemini(text, locale, meals, { key = process.env.GEMINI_API_KEY, fetchFn = fetch } = {}) {
  if (!key) throw new Error('GEMINI_API_KEY missing');
  const res = await fetchFn(`https://generativelanguage.googleapis.com/v1beta/models/${MODEL}:generateContent`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json', 'x-goog-api-key': key },
    signal: AbortSignal.timeout(AI_TIMEOUT_MS),
    body: JSON.stringify({
      systemInstruction: { parts: [{ text: systemPrompt(locale) }] },
      contents: [{ role: 'user', parts: [{ text: `Menu: ${menuForPrompt(meals, locale)}\n\nCustomer: ${text}` }] }],
      generationConfig: { responseMimeType: 'application/json', responseSchema: RESPONSE_SCHEMA, temperature: 0.4 },
    }),
  });
  const body = await res.json();
  if (!res.ok) throw new Error(`Gemini ${res.status}: ${body.error?.message}`);
  const out = body.candidates?.[0]?.content?.parts?.map((p) => p.text).join('') ?? '';
  return JSON.parse(out).suggestions;
}

/// 10 questions per user per hour, counted in aiUsage/{uid} (worker only).
async function takeQuota(db, uid, nowMs) {
  const ref = db.collection('aiUsage').doc(uid);
  return db.runTransaction(async (tx) => {
    const snap = await tx.get(ref);
    const start = snap.get('windowStart')?.toMillis?.() ?? 0;
    const count = snap.get('count') ?? 0;
    if (nowMs - start >= 3_600_000) {
      tx.set(ref, { count: 1, windowStart: new Date(nowMs) });
      return true;
    }
    if (count >= AI_PER_HOUR) return false;
    tx.update(ref, { count: count + 1 });
    return true;
  });
}

/// Returns a short log line.
export async function processAiRequest(db, id, { ask = askGemini, retryDelayMs = 1500 } = {}) {
  const ref = db.collection('aiRequests').doc(id);
  const req = (await ref.get()).data();
  if (!req || req.status !== 'pending') return null;
  const reject = async (errorCode) => {
    await ref.update({ status: 'rejected', errorCode, processedAt: FieldValue.serverTimestamp() });
    return `ai ${id} rejected: ${errorCode}`;
  };

  const nowMs = Date.now();
  const text = typeof req.text === 'string' ? req.text.trim() : '';
  const locale = AI_LOCALES.includes(req.locale) ? req.locale : 'fr';
  if (nowMs - (req.createdAt?.toMillis?.() ?? 0) > MAX_REQUEST_AGE_MS) return reject('expired');
  if (!text || text.length > AI_TEXT_MAX) return reject('bad-text');
  if (!(await takeQuota(db, req.uid, nowMs))) return reject('rate-limited');

  const snap = await db.collection('meals').where('available', '==', true).get();
  const meals = snap.docs.map((d) => ({ id: d.id, ...d.data() }));

  let suggestions = [];
  let source = 'ai';
  let note = '';
  try {
    let raw;
    try {
      raw = await ask(text, locale, meals);
    } catch (e) {
      // Gemini's free tier is sometimes "overloaded" (503) or rate limited
      // (429) for a moment: one more try before the keyword fallback.
      if (!/Gemini (503|429)/.test(e.message)) throw e;
      await new Promise((r) => setTimeout(r, retryDelayMs));
      raw = await ask(text, locale, meals);
    }
    suggestions = filterSuggestions(raw, meals);
  } catch (e) {
    note = ` (${e.name === 'TimeoutError' ? 'timeout' : e.message})`;
  }
  if (suggestions.length === 0) {
    suggestions = keywordMatch(text, meals, locale);
    source = 'fallback';
  }
  await ref.update({ status: 'done', suggestions, source, processedAt: FieldValue.serverTimestamp() });
  return `ai ${id} ${source}: ${suggestions.map((s) => s.mealId).join(', ')}${note}`;
}
