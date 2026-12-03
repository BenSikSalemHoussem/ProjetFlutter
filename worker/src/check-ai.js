// M0 check: the Gemini key (worker/.env, git-ignored) answers one request.
// The key never goes into the app: the app writes a request doc, the worker calls Gemini.
//
// Usage: npm run check:ai
const key = process.env.GEMINI_API_KEY;
const model = process.env.GEMINI_MODEL ?? 'gemini-flash-lite-latest';
if (!key) throw new Error('GEMINI_API_KEY missing: add it to worker/.env');

const res = await fetch(
  `https://generativelanguage.googleapis.com/v1beta/models/${model}:generateContent`,
  {
    method: 'POST',
    headers: { 'Content-Type': 'application/json', 'x-goog-api-key': key },
    body: JSON.stringify({
      contents: [{ parts: [{ text: 'Suggest one Tunisian dish for dinner in one short sentence.' }] }],
    }),
  },
);
const body = await res.json();
if (!res.ok) throw new Error(`Gemini ${res.status}: ${body.error?.message}`);
console.log(`Gemini OK (${model}):`, body.candidates[0].content.parts.map((p) => p.text).join('').trim());
