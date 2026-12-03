// M0 check: the Stripe TEST key (worker/.env, git-ignored) creates a PaymentIntent.
// Tries each currency so we know which one the app can use.
//
// Usage: npm run check:stripe
const key = process.env.STRIPE_SECRET_KEY;
if (!key?.includes('_test_')) throw new Error('STRIPE_SECRET_KEY missing or not a TEST key (worker/.env)');

async function createPaymentIntent(amount, currency) {
  const res = await fetch('https://api.stripe.com/v1/payment_intents', {
    method: 'POST',
    headers: { Authorization: `Bearer ${key}`, 'Content-Type': 'application/x-www-form-urlencoded' },
    body: new URLSearchParams({
      amount: String(amount),
      currency,
      'automatic_payment_methods[enabled]': 'true',
      'metadata[source]': 'm0-check',
    }),
  });
  return { ok: res.ok, body: await res.json() };
}

// TND has 3 decimals (millimes); EUR has 2 (cents). 25.500 TND / 25.50 EUR.
for (const [amount, currency] of [[25500, 'tnd'], [2550, 'eur']]) {
  const { ok, body } = await createPaymentIntent(amount, currency);
  console.log(
    ok
      ? `${currency.toUpperCase()}: OK ${body.id} status=${body.status} livemode=${body.livemode}`
      : `${currency.toUpperCase()}: refused (${body.error?.code ?? body.error?.type}) ${body.error?.message}`,
  );
}
