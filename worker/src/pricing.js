// Pure order pricing (no Firestore): tested alone in test/pricing.test.js.
import { MAX_QTY, MAX_LINES } from './config.js';

export class OrderError extends Error {
  constructor(code, mealId) {
    super(mealId ? `${code}: ${mealId}` : code);
    this.code = code;
    this.mealId = mealId ?? null;
  }
}

/// Merges duplicate meal lines (sum of quantities).
export function mergeItems(items) {
  if (!Array.isArray(items) || items.length === 0) throw new OrderError('empty-cart');
  const merged = new Map();
  for (const it of items) {
    const mealId = typeof it?.mealId === 'string' ? it.mealId : '';
    const qty = it?.qty;
    if (!mealId) throw new OrderError('bad-item');
    if (!Number.isInteger(qty) || qty < 1) throw new OrderError('bad-quantity', mealId);
    merged.set(mealId, (merged.get(mealId) ?? 0) + qty);
  }
  if (merged.size > MAX_LINES) throw new OrderError('too-many-lines');
  for (const [mealId, qty] of merged) {
    if (qty > MAX_QTY) throw new OrderError('bad-quantity', mealId);
  }
  return [...merged].map(([mealId, qty]) => ({ mealId, qty }));
}

/// meals: Map mealId -> meal data (or undefined when the doc does not exist).
/// Returns the order lines with name/price snapshots and the total, computed
/// ONLY from Firestore prices (the phone never sends a price).
export function buildOrderLines(meals, items) {
  const lines = mergeItems(items).map(({ mealId, qty }) => {
    const meal = meals.get(mealId);
    if (!meal) throw new OrderError('unknown-meal', mealId);
    if (meal.available !== true) throw new OrderError('meal-unavailable', mealId);
    if (!Number.isInteger(meal.priceMillimes) || meal.priceMillimes <= 0) {
      throw new OrderError('meal-unavailable', mealId);
    }
    return {
      mealId,
      name: meal.name,
      nameFr: meal.nameFr ?? meal.name,
      nameAr: meal.nameAr ?? meal.name,
      unitPriceMillimes: meal.priceMillimes,
      qty,
    };
  });
  const totalMillimes = lines.reduce((sum, l) => sum + l.unitPriceMillimes * l.qty, 0);
  return { lines, totalMillimes };
}
