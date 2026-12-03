# Orders module (M3, student C; worker side: student D)

Checkout, order confirmation, the Orders tab and live tracking.

## How an order is created (no Cloud Functions on the free plan)

```text
Phone                          Firestore                        Laptop worker (npm start)
checkout ──► orderRequests/{id} {uid, items:[{mealId,qty}], address, phone, note,
                                 paymentMethod, status:"pending", createdAt}
                                         ──────────────────────► validate + price from meals
                               orders/{id}  (same id, total)   ◄── transaction
            ◄── request.status = "done" | "rejected" + errorCode
confirmation screen (orderId)
```

- The phone sends **meal ids and quantities only**. The rules refuse a
  client-created `orders` document and any extra field (price, total) on a
  request (`firestore.rules`, block `orderRequests`).
- The worker refuses requests older than 30 s; the phone gives up after 40 s
  and says the server is not answering. So an order is never created after
  the phone reported a failure.

## Files

| File | Role |
|---|---|
| `models/order_status.dart` | `OrderStatus` (codes `received`… `on_the_way`, `next`), `PaymentStatus`, translated labels |
| `models/order.dart` | `Order` + `OrderLine` (names in 3 languages and prices frozen by the worker) |
| `services/orders_service.dart` | `placeOrder` (request + wait for the answer), `watchMyOrders`, `watchOrder` |
| `services/payment_gateway.dart` | `PaymentGateway` interface, `CashGateway` (B3 adds Stripe) |
| `providers/orders_provider.dart` | Live list (active / past), `checkout()` steps, reset on logout |
| `screens/checkout_screen.dart` | Screen #8: summary, validated form (prefilled from profile), payment radio, offline guard |
| `screens/order_confirmation_screen.dart` | Screen #9: Lottie, order number, server total |
| `screens/orders_screen.dart` | Screen #10: TabBar Active / Past |
| `screens/order_tracking_screen.dart` | Screen #11: live order (notification target in M4) |
| `widgets/status_stepper.dart` | 4 steps, current one grows (AnimatedContainer), times fade in (AnimatedOpacity) |

## Requirements covered

- **Firestore (read, live)**: `services/orders_service.dart:67`; request write `:31`, answer wait `:57`.
- **Validated form**: `screens/checkout_screen.dart` (address, phone, note ≤ 200).
- **Passing arguments**: `pushReplacementNamed(… OrderArgs(orderId))` (`screens/checkout_screen.dart:89`, `screens/order_confirmation_screen.dart:85`).
- **TabBar**: `screens/orders_screen.dart:23`.
- **Implicit animations**: `widgets/status_stepper.dart:38`, `:74`, `:89`.
- **Lottie**: `screens/order_confirmation_screen.dart:48`.
- **Checkout steps**: `providers/orders_provider.dart:97` (refresh prices `:114`, pay `:129`, clear cart `:130`).

## Likely questions

- **Why not create the order from the phone?** The phone can be modified;
  it could send any price. Only the worker (Admin SDK) writes `orders`, with
  prices read from Firestore.
- **Why does the confirmation show a total that can differ from the cart?**
  It is the worker's total, the only one that counts.
- **What if the worker is stopped?** After 40 s the app shows "the restaurant
  server is not answering" and the cart is kept. The request expires.
- **Why a `PaymentGateway` interface?** Checkout calls `pay(orderId)` and does
  not care whether it is cash or card; B3 adds Stripe without touching checkout.
