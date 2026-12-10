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

// AI assistant (bonus B2).
export const AI_TEXT_MAX = 300;
export const AI_PER_HOUR = 10; // questions per user per hour
export const AI_TIMEOUT_MS = 12_000; // Gemini call; the app waits 30 s in total
export const AI_MAX_SUGGESTIONS = 3;
export const AI_LOCALES = ['fr', 'en', 'ar'];
