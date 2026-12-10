import { test } from 'node:test';
import assert from 'node:assert/strict';
import { filterSuggestions, keywordMatch } from '../src/aiSuggest.js';
import { askGemini } from '../src/ai.js';
import { menuForPrompt, systemPrompt } from '../src/aiPrompt.js';

const meals = [
  { id: '1', name: 'Tandoori Chicken', nameFr: 'Poulet tandoori', category: 'Chicken', priceMillimes: 27000 },
  { id: '2', name: 'Chicken Couscous', nameFr: 'Couscous au poulet', category: 'Chicken', priceMillimes: 25000 },
  { id: '3', name: 'Massaman Beef Curry', nameFr: 'Curry massaman au bœuf', category: 'Beef', priceMillimes: 33000 },
  { id: '4', name: 'Fish Pie', nameFr: 'Gratin de poisson', category: 'Seafood', priceMillimes: 30000 },
  { id: '5', name: 'Chocolate Cake', nameFr: 'Gâteau au chocolat', category: 'Dessert', priceMillimes: 12000 },
];

test('filter: unknown and duplicate ids dropped, empty reason dropped, max 3', () => {
  const raw = [
    { mealId: '99', reason: 'invented' },
    { mealId: '1', reason: 'good' },
    { mealId: '1', reason: 'again' },
    { mealId: '2', reason: '' },
    { mealId: '3', reason: 'x'.repeat(500) },
    { mealId: '4', reason: 'fish' },
    { mealId: '5', reason: 'cake' },
  ];
  const out = filterSuggestions(raw, meals);
  assert.deepEqual(out.map((s) => s.mealId), ['1', '3', '4']);
  assert.equal(out[1].reason.length, 200);
  assert.deepEqual(filterSuggestions(undefined, meals), []);
});

test('keyword fallback: "épicé avec du poulet" -> spicy chicken first', () => {
  const out = keywordMatch("quelque chose d'épicé avec du poulet", meals, 'fr');
  assert.equal(out[0].mealId, '1'); // chicken (+3) and tandoori (+2)
  assert.ok(out.some((s) => s.mealId === '2'));
  assert.equal(out[0].reason, 'Correspond à votre demande.');
});

test('keyword fallback: Arabic and English words', () => {
  assert.equal(keywordMatch('أريد سمك', meals, 'ar')[0].mealId, '4');
  assert.equal(keywordMatch('something sweet', meals, 'en')[0].mealId, '5');
});

test('keyword fallback never empty: chef suggestions, one per category', () => {
  const out = keywordMatch('bonjour', meals, 'en');
  assert.deepEqual(out.map((s) => s.mealId), ['1', '3', '4']);
  assert.equal(out[0].reason, "Chef's suggestion.");
});

test('prompt: menu names in the customer language, price in TND', () => {
  const menu = JSON.parse(menuForPrompt(meals.slice(0, 1), 'fr'));
  assert.deepEqual(menu, [{ id: '1', name: 'Poulet tandoori', category: 'Chicken', priceTnd: 27 }]);
  assert.match(systemPrompt('ar'), /Arabic/);
});

test('askGemini reads the JSON answer (fetch mocked)', async () => {
  let sent;
  const fetchFn = async (url, init) => {
    sent = JSON.parse(init.body);
    return {
      ok: true,
      json: async () => ({ candidates: [{ content: { parts: [{ text: '{"suggestions":[{"mealId":"1","reason":"Épicé"}]}' }] } }] }),
    };
  };
  const out = await askGemini('épicé', 'fr', meals, { key: 'k', fetchFn });
  assert.deepEqual(out, [{ mealId: '1', reason: 'Épicé' }]);
  assert.equal(sent.generationConfig.responseMimeType, 'application/json');
  assert.match(sent.contents[0].parts[0].text, /Customer: épicé/);
});

test('askGemini throws on an HTTP error (-> fallback)', async () => {
  const fetchFn = async () => ({ ok: false, status: 429, json: async () => ({ error: { message: 'quota' } }) });
  await assert.rejects(askGemini('x', 'fr', meals, { key: 'k', fetchFn }), /429/);
});
