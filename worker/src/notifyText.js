// Push texts per status, in the customer's language (users/{uid}.locale).
// Falls back to French when the locale is missing or unknown.
const TEXTS = {
  en: {
    received: ['Order received', 'We got your order #{n}. The kitchen starts soon.'],
    preparing: ['Your order is being prepared', 'Order #{n} is in the kitchen.'],
    on_the_way: ['Your order is on the way', 'Order #{n} has left the restaurant.'],
    delivered: ['Order delivered', 'Enjoy your meal! Order #{n} was delivered.'],
  },
  fr: {
    received: ['Commande reçue', 'Nous avons bien reçu votre commande n° {n}.'],
    preparing: ['Votre commande est en préparation', 'La commande n° {n} est en cuisine.'],
    on_the_way: ['Votre commande est en route', 'La commande n° {n} a quitté le restaurant.'],
    delivered: ['Commande livrée', 'Bon appétit ! La commande n° {n} a été livrée.'],
  },
  ar: {
    received: ['تم استلام الطلب', 'استلمنا طلبك رقم {n}.'],
    preparing: ['طلبك قيد التحضير', 'الطلب رقم {n} في المطبخ.'],
    on_the_way: ['طلبك في الطريق', 'غادر الطلب رقم {n} المطعم.'],
    delivered: ['تم توصيل الطلب', 'بالهناء والشفاء! تم توصيل الطلب رقم {n}.'],
  },
};

/// Same short number as the app (Order.number): first 6 characters, upper case.
export const orderNumber = (orderId) => orderId.slice(0, 6).toUpperCase();

export function notifyText(locale, status, orderId) {
  const lang = TEXTS[locale] ? locale : 'fr';
  const pair = TEXTS[lang][status];
  if (!pair) throw new Error(`no push text for status ${status}`);
  const n = orderNumber(orderId);
  return { title: pair[0], body: pair[1].replace('{n}', n) };
}
