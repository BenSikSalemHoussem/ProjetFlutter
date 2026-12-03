# Stage 5: Initial Zoom Out Review

**Target:** `docs/designs/food-ordering-app.md` (full file, lines 1–1458)
**Context given to reviewers:** `docs/REQUIREMENTS.md`, `concepts_brief.md`
**Date:** 2026-12-03

## Reviewer Status

| Reviewer | Status | Result |
| --- | --- | --- |
| `egm-zoom-out` (scope and simplicity) | completed | Approve with changes: 0 Blocker, 6 Major, 6 Nit |
| `egm-inventive-catalyst` (false trade-offs) | completed | No Blocker: 6 Major, 2 Nit |

Both reviewers say the problem statement is clear. Both also say the core architecture fits the problem: server-side pricing in `placeOrder`, separate `status` and `paymentStatus`, cash as the default, and Firestore cache plus sqflite for phone-only data.

The main criticism is that the design keeps adding production-grade machinery to bonus paths and optional features. That extra machinery works against problem #5: each student must be able to explain their part.

After merging duplicates, there are **10 Major** and **7 Nit** findings.

---

## Where the two reviewers disagree

Two topics got opposite recommendations. You need to pick a side for each.

| Topic | Zoom-out says | Inventive catalyst says |
| --- | --- | --- |
| Making bonuses removable (M1) | Keep the git tag and the bonus folders. Drop `--dart-define` flags and the `AppModules` registry. | Keep the flags and the git tag. Drop the per-bonus "how to remove" READMEs. |
| Unpaid card orders (M2) | Drop the 30-minute timeout, `confirmPendingPayments` and `payment_recovery.dart`. Keep only "Retry payment". | Keep the timeout, but cancel the Stripe PaymentIntent before marking the order `failed`, so a late payment can't succeed. |

Both reviewers agree on the minimum for each topic: there are too many mechanisms, and the ones that stay must not contradict each other.

---

## Major findings

### M1. Bonus isolation is over-built and still leaks into the mandatory build
- **Reviewers:** zoom-out (Major 1), inventive catalyst (Finding 8)
- **Where:** §3 tree and dependency rules (L224–263); 1.5 `features.dart` and 1.6 `app_modules.dart` (L796–806); dart-define flags (L758); 3.6 (L1057–1061); 3.13 (L1115); 3.21 (L1164); 4.3 (L1229–1232); 6.2 (L1324–1330); G7 (L61)
- **Problem:** G7 is met by three separate mechanisms: the `mandatory-only` git tag, compile-time flags with a plugin-style `AppModules` registry, and per-bonus removal READMEs. Isolation still leaks:
  - `placeOrder` already accepts `"card"` and writes `pending`.
  - `decideNotifications` has card branches.
  - The admin query filters on `paymentStatus`.
  - The offline banner and stub break the rule "only `app_modules.dart` imports `bonus/`", and the doc never says where the stub lives.
  - M0 pins `flutter_stripe` and `connectivity_plus` in the mandatory build, so the "remove packages" steps undo M0.
  - A forgotten `--dart-define` on demo day hides a bonus without any error.
- **Recommendation:** Keep at most two mechanisms (see the disagreement table above). Restate G7 honestly: the card enum and `paymentStatus` exist in core, and removing Stripe means removing the card option from checkout. Whichever mechanisms stay, fix the offline-stub contradiction with the dependency rule.

### M2. Payment recovery is production-grade for a test-mode bonus, and its timeout can contradict Stripe
- **Reviewers:** zoom-out (Major 2), inventive catalyst (Finding 6)
- **Where:** §6 unpaid-order rules (L319–321); CUJ 8 (L168); 8.1 `confirmPendingPayments`, 30-minute timeout, idempotencyKey (L1378–1385); 8.4 `payment_recovery.dart` (L1400–1402); `PENDING_TIMEOUT_MIN` (L1145); timeout tests (L1389)
- **Problem:** Three recovery paths overlap: re-check on app start, auto-fail after 30 minutes, and "Retry payment". The extra callable `confirmPendingPayments` is missing from the §8 function table, and Alternative L still says "five short functions". The timeout has no stated priority over a real Stripe success. A payment that succeeds late can leave a `failed` order that the customer has paid, which is the exact problem Alternative D was rejected for.
- **Recommendation:** Either drop the timeout and its machinery (zoom-out), or keep it but always fetch the intent first and cancel it on Stripe before writing `failed` (catalyst). In both cases, make the §8 table and the Alternative L function count accurate.

### M3. The mandatory order flow fails completely if Blaze billing is refused
- **Reviewer:** inventive catalyst (Finding 1)
- **Where:** The Problem #2 and #4 (L27–32); big-picture diagram (L207–212); `orders` create = nobody (L335); "What counts as M0 failed" (L653–656); placeOrder (L1158–1166)
- **Problem:** Clients cannot create orders, so without Blaze `placeOrder` can't be deployed. That breaks CUJ 3, CUJ 4, the admin flow and G5, not only the push. The only plan is "tell the author". The brief itself notes that Tunisian cards may be rejected.
- **Recommendation:** The catalyst proposes a Firestore request queue:
  - The client writes `orderRequests/{id}`.
  - A processor reuses the pure modules and writes `orders/{id}`.
  - The processor runs as a trigger on Blaze, or as `node worker.js` on a laptop without Blaze.

  At minimum, write down a tested Plan B in M0 instead of an escalation.
- **Cost of the fix:** In laptop mode, a process must be running during the demo and a service-account key sits on that laptop. The order also shows up after about a second instead of returning straight away.

### M4. Two places try to open the notification target, and they race the splash screen
- **Reviewer:** inventive catalyst (Finding 2)
- **Where:** Opening the app from a notification (L381–388); 1.21 AuthProvider (L903); 1.22 Splash (L907); 4.2 NotificationRouter (L1221–1225)
- **Problem:** The pending route is opened from two places: AuthProvider when it becomes ready, and splash after its 1.5 s minimum. On a cold start, AuthProvider can push `/order-tracking` first. Splash's `pushReplacement('/home')` then replaces that screen, so the tracking screen is lost.
  - The order of `PushService.init()` / `getInitialMessage` relative to these two steps is never stated.
  - L388 ("dropped after login") contradicts L1225 ("stays pending").

  This is the hardest step to demo in G3.
- **Recommendation:** Have one owner. NotificationRouter only records the target. The startup decision runs `pushNamedAndRemoveUntil('/home')` and then pushes the target. Once the shell is mounted, `handle()` pushes immediately. State that `getInitialMessage` is awaited before splash decides.

### M5. The fallback local notification and the server push give duplicate "order received" notifications
- **Reviewer:** inventive catalyst (Finding 3)
- **Where:** order and push sequence (L371–374); Alternative G (L529); 3.7 checkout step 5 (L1079); `showLocalOrderReceived` (L1219); 4.3 (L1230–1232); message format (L1246) vs L385
- **Problem:** The local notification always fires, and the server push "received" fires too. In the normal case the customer sees two identical notifications during the CUJ 3 demo. Also, L385 says foreground messages are data-only, but L1246 gives every message a `notification` block.
- **Recommendation:** Use the same Android notification tag on both, for example `order_<id>_received`, so the second one replaces the first. Fix the L385/L1246 wording.

### M6. The push language is stored on the user document and is often missing or wrong
- **Reviewer:** inventive catalyst (Finding 4)
- **Where:** `users.locale` and `fcmTokens` (L310–311); SettingsProvider (L878); `registerToken` (L1217); `notifyText` fallback to FR (L1239); CUJ 4 (L129)
- **Problem:** `users.locale` is written only when the language is changed while signed in. A user who picked Arabic before login, or who never opened Settings, gets French pushes. Two phones on one account with different languages can't both be right.
- **Recommendation:** Store `locale` on each `fcmTokens/{token}` document. `registerToken` already writes it at login and refresh, and `setLocale` updates it. Send one multicast per locale and drop `users.locale`.

### M7. The cart keeps a copy of name and price, which breaks the design's own "one source" rule
- **Reviewers:** inventive catalyst (Finding 5), zoom-out (Nit 2)
- **Where:** CartProvider (L299); `cart_items` (L442, L1020, L1030); `refreshPrices` (L1039); checkout step 1 (L1075); Alternative K (L549–553)
- **Problem:** Alternative K rejects copying meals into sqflite because two copies can show different prices, yet `cart_items` stores `name` and `unit_price`. That copy is the only reason `refreshPrices` and the "prices changed, stop" checkout path exist. `placeOrder` already computes the real total, so this is a second pricing path.
- **Recommendation:** Store only `(mealId, qty)` and read name, price and availability from `MenuProvider`'s Firestore stream, which also works offline from the cache. Drop `refreshPrices`. To keep a "price changed" guard, send `expectedTotalMillimes` and let `placeOrder` reject a mismatch.

### M8. The admin "new order" push isn't required and adds a second audience everywhere
- **Reviewer:** zoom-out (Major 3)
- **Where:** L62; §8 onOrderWritten (L347, L374); `new_order` routing (L1224); 4.3 admins audience (L1229–1232); admin-token query (L1245); Alternative E (L513–517)
- **Problem:** The customer pushes already meet every push requirement. The admin screen is a live stream, so new orders appear there anyway. The admin push adds an audience dimension, a cross-user token query, a second tap target, role-based routing and a whole alternative.
- **Recommendation:** Notify only the order's customer. Remove the admins audience, `new_order` and Alternative E. A count badge on the admin screen is enough of a cue.

### M9. The `notifyResult` write-back makes the trigger write to the document it watches
- **Reviewers:** zoom-out (Major 5), inventive catalyst (Finding 7)
- **Where:** `notifyResult` field (L313); L347; L1234; 4.5 step 5 (L1248); L1253
- **Problem:** `onOrderWritten` writes to `orders/{id}`, which fires `onOrderWritten` again. Every status change costs two runs and an extra snapshot sent to clients. The only protection against a loop is one ignore clause, plus a test whose only job is to guard it. The only gain is debugging, which the logs already cover.
- **Recommendation:** Remove `notifyResult` and rely on structured logs, or write to `orders/{id}/notifyLog/{eventId}`. Both reviewers prefer logs only.

### M10. The AI bonus has a rate limiter and a three-language keyword engine it doesn't need
- **Reviewer:** zoom-out (Major 4)
- **Where:** `aiUsage` (L315, L337); `AI_RATE_LIMIT` (L1145); 7.1 steps 3 and 7 (L1343, L1347); `resource-exhausted` (L856); cost NFR (L603); 7.3 tests (L1356)
- **Problem:** The Gemini key lives in a project without billing, so the free quota already caps cost. A per-user limiter (with its own collection, rule, error mapping and tests) guards against a threat that doesn't exist with about four demo users. The FR/EN/AR keyword-scoring fallback is a second recommendation engine that someone has to explain.
- **Recommendation:** Drop `aiUsage` and the rate limit. Make the fallback trivial (a category match, else 3 random available meals), or use the normal error state with Retry.

### M11. Too many concepts for students to explain, and the brief's authorship step was lost
- **Reviewer:** zoom-out (Major 6)
- **Where:** The Problem #5 (L33); §14 ownership (L476–485); Q3 (L85); §5 `ChangeNotifierProxyProvider` (L303); 1.14 `runGuarded` mixin (L860–862); 1.6 `AppModules`; rules tests
- **Problem:** The design rejects TypeScript and go_router because they are hard to explain, yet it adds a module registry, proxy providers, a generic `runGuarded` mixin that hides the course's `isLoading`/`errorMessage` pattern, a gateway interface, an emulator rules-test harness and idempotency keys. The student who owns the server side carries most of the load. The brief's rule that "each student makes one change in their own module before the oral" is missing from the milestones.
- **Recommendation:** Apply M1, M2, M8, M9 and M10. Write the course pattern explicitly in each provider instead of a shared mixin. Add the "one change per student" step to M5's exit criteria.

> Count note: M11 is a summary finding, so the merged total is 10 independent Majors plus this one.

---

## Nits

| # | Finding | Where | Recommendation |
| --- | --- | --- | --- |
| N1 | `CartRepository` is an interface with one implementation. The cart is cleared on logout, so the `uid` column is not needed. | L241, L445, L1022–1024 | Use a concrete class. Either drop `uid` or stop clearing the cart on logout. |
| N2 | Low-level detail inside Technical Plan sections (FutureBuilder in `initState`, the `isAdmin()` expression, `strIngredient1..20`, the forbidden-API list, `PopScope`) | L289, L304, L339, L433, L473 | Keep these in the implementation steps and the README only. |
| N3 | `DATA_MODEL.md` is a "copy kept up to date" of §6–8, so the data contract has two sources | L1282 | Make one of them canonical and have the other link to it. |
| N4 | `/payment-result` is listed but no file creates it and `routes.dart` omits it | L251, L285, L788 | Add the file and route, or remove the mentions. |
| N5 | `flutter analyze` bar is "0 errors" in some places and "0 errors and 0 warnings" in another | L79, L474, L648 vs L1452 | Choose one bar. |
| N6 | Open Questions skip Q4. Non-Goals say "a few unit tests", but steps 4.6, 5.9, 7.3 and 8.2 add many more tests, including mocks and `firebase-functions-test` | L79, L83–87 | Renumber. Trim the bonus tests or update the non-goal. |
| N7 | Region and currency fallbacks (AI region, Alternatives O and P, EUR conversion) read like decided architecture | L179, L573–583, L1378 | Merge them into one "M0 contingencies" note and drop Alternative P. |

---

## Checked and judged sound (no change needed)

- Server-side `placeOrder` (rejection of Alternative B)
- Separate `status` / `paymentStatus`
- Cash as the default payment, with one order path for cash and card
- One nested Navigator
- Firestore cache for server data, sqflite for phone and third-party data (Alternative K)
- Plain JavaScript Cloud Functions
- M0 dependency spike with explicit failure criteria
- 15 screens versus the required 10 (a buffer in case tab bodies don't count)
- The traceability table
