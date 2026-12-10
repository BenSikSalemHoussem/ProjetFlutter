// AI assistant (bonus B2): pure parts, tested in test/ai.test.js.
import { AI_MAX_SUGGESTIONS } from './config.js';

/// Keeps only ids that are on the (available) menu, once each, at most 3,
/// with a non-empty reason cut to 200 characters.
export function filterSuggestions(raw, meals) {
  const known = new Set(meals.map((m) => m.id));
  const seen = new Set();
  const out = [];
  for (const s of Array.isArray(raw) ? raw : []) {
    const id = String(s?.mealId ?? '');
    const reason = String(s?.reason ?? '').trim().slice(0, 200);
    if (!known.has(id) || seen.has(id) || !reason) continue;
    seen.add(id);
    out.push({ mealId: id, reason });
    if (out.length === AI_MAX_SUGGESTIONS) break;
  }
  return out;
}

// Fallback when Gemini fails: words of the question -> categories / hints.
const CATEGORY_WORDS = {
  Chicken: ['poulet', 'chicken', 'دجاج', 'volaille'],
  Beef: ['boeuf', 'bœuf', 'viande', 'beef', 'meat', 'لحم', 'kefta', 'agneau'],
  Seafood: ['poisson', 'fish', 'mer', 'seafood', 'crevette', 'crevettes', 'prawn', 'shrimp', 'calamar', 'thon', 'tuna', 'سمك', 'بحري', 'جمبري'],
  Pasta: ['pates', 'pâtes', 'pasta', 'spaghetti', 'linguine', 'معكرونة', 'مكرونة'],
  Dessert: ['dessert', 'sucre', 'sucré', 'gateau', 'gâteau', 'sweet', 'cake', 'chocolat', 'chocolate', 'حلو', 'حلوى', 'تحلية'],
};
const SPICY_WORDS = ['epice', 'épicé', 'epicee', 'épicée', 'piquant', 'piquante', 'spicy', 'hot', 'حار', 'harissa'];
const SPICY_DISHES = ['curry', 'chilli', 'chili', 'tandoori', 'cajun', 'harissa', 'spic', 'jerk', 'shawarma', 'kefta', 'massaman', 'rendang'];

const FALLBACK_REASON = {
  match: { fr: 'Correspond à votre demande.', en: 'Matches what you asked for.', ar: 'يتوافق مع طلبك.' },
  chef: { fr: 'Suggestion du chef.', en: "Chef's suggestion.", ar: 'اقتراح الطاهي.' },
};

const words = (text) =>
  text
    .toLowerCase()
    .split(/[^\p{L}\p{N}]+/u)
    .filter((w) => w.length >= 3);

/// Scores each meal against the question. Never empty: with no match it
/// returns one dish from each of 3 categories ("chef's suggestion").
export function keywordMatch(text, meals, locale = 'fr') {
  const asked = words(text);
  const has = (list) => asked.some((w) => list.includes(w));
  const spicy = has(SPICY_WORDS);
  const scored = meals.map((m) => {
    let score = 0;
    if (has(CATEGORY_WORDS[m.category] ?? [])) score += 3;
    const names = words([m.name, m.nameFr, m.nameAr].filter(Boolean).join(' '));
    if (spicy && SPICY_DISHES.some((d) => names.some((n) => n.startsWith(d)))) score += 2;
    score += 2 * asked.filter((w) => w.length >= 4 && names.includes(w)).length;
    return { m, score };
  });
  const lang = FALLBACK_REASON.match[locale] ? locale : 'fr';
  const best = scored.filter((s) => s.score > 0).sort((a, b) => b.score - a.score || a.m.priceMillimes - b.m.priceMillimes);
  if (best.length > 0) {
    return best.slice(0, AI_MAX_SUGGESTIONS).map(({ m }) => ({ mealId: m.id, reason: FALLBACK_REASON.match[lang] }));
  }
  const picks = [];
  for (const cat of ['Chicken', 'Beef', 'Seafood', 'Pasta', 'Dessert']) {
    const m = meals.find((x) => x.category === cat);
    if (m) picks.push({ mealId: m.id, reason: FALLBACK_REASON.chef[lang] });
    if (picks.length === AI_MAX_SUGGESTIONS) break;
  }
  return picks;
}
