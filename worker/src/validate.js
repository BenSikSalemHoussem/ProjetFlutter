// Pure validation of an orderRequests document (same rules as the app forms).
import { ADDRESS_MIN, ADDRESS_MAX, NOTE_MAX, PAYMENT_METHODS, MAX_REQUEST_AGE_MS } from './config.js';
import { OrderError } from './pricing.js';

const PHONE = /^(\+216)?\d{8}$/;

/// Returns the cleaned fields or throws OrderError.
/// createdAtMs: server time of the request; clientSentAtMs: phone time; nowMs: worker time.
export function validateRequest(req, { createdAtMs, clientSentAtMs, nowMs }) {
  if (!Number.isFinite(createdAtMs)) throw new OrderError('bad-request');
  if (nowMs - createdAtMs > MAX_REQUEST_AGE_MS) throw new OrderError('expired');
  if (Number.isFinite(clientSentAtMs) && createdAtMs - clientSentAtMs > MAX_REQUEST_AGE_MS) {
    throw new OrderError('expired');
  }

  const address = typeof req.address === 'string' ? req.address.trim() : '';
  if (address.length < ADDRESS_MIN || address.length > ADDRESS_MAX) throw new OrderError('bad-address');

  const phone = typeof req.phone === 'string' ? req.phone.replaceAll(' ', '') : '';
  if (!PHONE.test(phone)) throw new OrderError('bad-phone');

  const note = typeof req.note === 'string' ? req.note.trim() : '';
  if (note.length > NOTE_MAX) throw new OrderError('bad-note');

  if (!PAYMENT_METHODS.includes(req.paymentMethod)) throw new OrderError('bad-payment-method');

  return { address, phone, note, paymentMethod: req.paymentMethod };
}
