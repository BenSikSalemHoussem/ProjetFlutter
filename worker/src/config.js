// Worker constants (the design's functions/config.js).
export const MAX_QTY = 20;
export const MAX_LINES = 30;
export const NOTE_MAX = 200;
export const ADDRESS_MIN = 10;
export const ADDRESS_MAX = 200;

// A request is refused when it is older than this when the worker sees it,
// or when it reached the server this long after the phone sent it (it was
// queued offline). The app gives up after 40 s, so the worker never creates
// an order the app has already reported as failed.
export const MAX_REQUEST_AGE_MS = 30_000;

export const PAYMENT_METHODS = ['cash', 'card']; // card = Stripe test payment (bonus B3)

// Android channel created by the app (PushService.ordersChannel).
export const NOTIFICATION_CHANNEL = 'orders_channel';

// Card payment (bonus B3). Stripe refuses TND (checked in M0), so the card is
// charged in EUR at this fixed TEST rate; the app keeps showing TND.
export const STRIPE_CURRENCY = 'eur';
export const TND_PER_EUR = 3.4;
export const PAYMENT_TIMEOUT_MS = 30 * 60_000; // unpaid card order -> failed
export const PAYMENT_SWEEP_MS = 2 * 60_000; // re-check unpaid card orders
