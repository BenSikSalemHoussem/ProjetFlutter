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

export const PAYMENT_METHODS = ['cash']; // 'card' is added by bonus B3.

// Android channel created by the app (PushService.ordersChannel).
export const NOTIFICATION_CHANNEL = 'orders_channel';
