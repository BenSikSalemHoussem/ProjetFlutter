# Card payment bonus (B3, students C app side, D worker side)

Spec bonus: "Online payment, full flow (cart → payment → confirmation) in
test/sandbox mode, each transaction saved in Firestore". Stripe **test mode**
only: no real money, test cards only.

## Test cards

| Card | Result |
|---|---|
| `4242 4242 4242 4242` | paid |
| `4000 0000 0000 9995` | declined (insufficient funds) |
| `4000 0000 0000 0002` | declined |

Any future expiry date (e.g. 12/34), any CVC (e.g. 123).

## How it works

```text
Checkout (card) ──► orderRequests ──► worker: orders/{id}
                                       paymentStatus: "pending"  (hidden from the
                                       admin, no push yet)
StripeGateway.pay(orderId)
  1. paymentRequests {action: "start"} ──► worker: Stripe PaymentIntent
                                            amount = stored total → EUR cents
                                            ◄── clientSecret
  2. Stripe payment sheet (card typed in Stripe's UI, never in our code)
  3. paymentRequests {action: "confirm"} ──► worker: retrieve the intent
         succeeded + same amount + same orderId → payments/{pi} + order "paid"
         → the admin sees it, the "order received" push is sent
Worker, every 2 minutes: unpaid card orders are checked with Stripe again
  (paid, app killed before "confirm" → paid) or marked "failed" after 30 min.
```

- **Why the worker?** Creating and checking a payment needs the Stripe
  **secret** key; it stays in `worker/.env`. The app only has the
  **publishable** key (public by design: it can only show the payment sheet).
- **Why the amount is computed on the server:** the app never sends a price.
  The worker charges the total it stored when it created the order, and
  checks that Stripe received exactly that amount for that order.
- **Currency:** Stripe refuses TND (checked in M0). The card is charged in
  EUR at a fixed test rate, `TND_PER_EUR = 3.4` in `worker/src/config.js`
  (38.000 TND → 11,18 €). The app keeps showing TND.
- **Sheet closed or card declined:** the order stays "Paiement en attente"
  with a **Payer maintenant** button (confirmation and tracking screens). The
  same PaymentIntent is reused, so the customer cannot be charged twice.
- **One PaymentIntent per order:** Stripe idempotency key `order-<id>`.
- No interstitial ad while the sheet is open (`AdsService.paymentInProgress`).

## Files

| File | Role |
|---|---|
| `stripe_gateway.dart` | `PaymentGateway` "card": start → sheet → confirm, SnackBars |
| `payment_service.dart` | writes `paymentRequests`, waits for the worker's answer |
| `pay_now_button.dart` | "Payer maintenant" under an unpaid card order |
| `worker/src/payments.js` | requests (start/confirm), settle the order, 2-minute sweep |
| `worker/src/paymentRules.js` | TND→EUR amount, who may pay, Stripe result → paid/failed (tested) |
| `worker/src/stripe.js` | two Stripe REST calls (create, retrieve), test key only |
| `firestore.rules` (`paymentRequests`, `payments`) | owner of the order only; payments written by the worker only |

Tests: `worker/test/payments.test.js`, `worker/test/rules.test.js`
(paymentRequests).

## Test it by hand

1. Worker running (`npm start`).
2. Add a meal, *Commander*, choose **Carte bancaire (test Stripe)**,
   *Commander*. The sheet shows "TEST MODE" and the amount in €.
3. Pay with `4242 4242 4242 4242`, 12/34, 123 → "Paiement accepté", order
   "Payée", push "Commande reçue", the admin sees the order. Laptop log:
   `payment confirm <id>: paid`. Stripe dashboard (test mode) → Payments.
4. Another order: close the sheet → "Paiement annulé", the order shows
   *Payer maintenant* → pay with 4242 → "Payée".

## Removal

Remove `StripeGateway()` from `paymentGateways`
(`features/orders/services/payment_gateway.dart`) and the `PayNowButton` line
in `order_lines.dart`, delete this folder, `flutter_stripe` in pubspec, and
the payment parts of the worker. `FlutterFragmentActivity` and the AppCompat
theme can stay (harmless).
