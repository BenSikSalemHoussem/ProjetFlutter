// Minimal Stripe REST client (test mode only), no SDK dependency.
// The secret key stays in worker/.env, never in the app.
const API = 'https://api.stripe.com/v1';

function secretKey() {
  const key = process.env.STRIPE_SECRET_KEY;
  if (!key?.includes('_test_')) throw new Error('STRIPE_SECRET_KEY missing or not a TEST key (worker/.env)');
  return key;
}

async function call(method, path, { form, idempotencyKey } = {}) {
  const headers = { Authorization: `Bearer ${secretKey()}` };
  if (form) headers['Content-Type'] = 'application/x-www-form-urlencoded';
  if (idempotencyKey) headers['Idempotency-Key'] = idempotencyKey;
  const res = await fetch(`${API}${path}`, {
    method,
    headers,
    body: form ? new URLSearchParams(form) : undefined,
    signal: AbortSignal.timeout(15_000),
  });
  const body = await res.json();
  if (!res.ok) throw new Error(`Stripe ${res.status}: ${body.error?.message}`);
  return body;
}

/// One PaymentIntent per order: the idempotency key makes a second call for
/// the same order return the same intent instead of charging twice.
export const stripe = {
  createPaymentIntent: ({ amount, currency, orderId, uid }) =>
    call('POST', '/payment_intents', {
      idempotencyKey: `order-${orderId}`,
      form: {
        amount: String(amount),
        currency,
        // Methods come from the Stripe dashboard; no redirect-based method,
        // so the payment sheet never leaves the app (cards in the demo).
        'automatic_payment_methods[enabled]': 'true',
        'automatic_payment_methods[allow_redirects]': 'never',
        'metadata[orderId]': orderId,
        'metadata[uid]': uid,
        description: `Foodorder order ${orderId}`,
      },
    }),
  retrievePaymentIntent: (id) => call('GET', `/payment_intents/${encodeURIComponent(id)}`),
};
