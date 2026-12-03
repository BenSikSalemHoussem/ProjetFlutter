# Stage 8: Intermediate Zoom Out Review

**Target:** `docs/designs/food-ordering-app.md` (full file, lines 1–1458)
**Context given to the reviewer:** `docs/REQUIREMENTS.md`, `concepts_brief.md`, [zoom_out_report.md](zoom_out_report.md) (Z), [comprehension_report.md](comprehension_report.md) (C), [critic_report.md](critic_report.md) (CR)
**Date:** 2026-12-03

## Reviewer Status

| Reviewer | Status | Verdict |
| --- | --- | --- |
| `egm-zoom-out` | completed | Approve with changes: 0 Blocker, 6 Major, 9 Nit |

**Summary:** The design is not missing anything important. The risk is that if every Stage 5–7 recommendation is applied literally, the design gets bigger and starts contradicting itself. Most real risks found in Stages 6 and 7 go away once the Stage 5 removals are applied. Only a few need anything added.

The reviewer downgrades CR1 (the Blaze Blocker) to Major. Blaze is checked on day 0 of M0, before any feature code exists, so a written decision is enough and nothing needs to be built for it.

---

## Notes from the assistant (for you to weigh)

The reviewer's recommendations reverse two decisions you made during drafting. These need your explicit call:

1. **Nit 5 asks for a single `REGION` instead of `REGION` + `AI_REGION`.** During reconciliation you chose "Draft: REGION + AI_REGION". The reviewer's argument: M0 already calls Gemini from europe-west1 before any AI code exists, so the second constant is a contingency built in advance. The counter-argument: it's one constant, and if M0 shows Gemini rejects the region, the fix then is the same one line. Both are cheap, so this is a preference, not a risk.
2. **Major 3 drops the `--dart-define` flags and `AppModules`, and keeps only git tags.** This doesn't contradict an explicit decision of yours, but it changes how bonuses are switched off during the demo: you would check out a different tag instead of flipping a flag. The cost is having to rebuild the APK from another tag if a bonus breaks on demo day. With flags, the APK is also rebuilt, so the practical difference is small.

The reviewer keeps your decision "cart in sqflite from day 1": the cart still lives in sqflite, but it stores only `(mealId, qty)`.

---

## A. Verdict on each addition proposed in Stages 5–7

| Proposed addition | Verdict | Why |
| --- | --- | --- |
| Risks & Mitigations section (CR1) | **Keep, small**: at most 8–10 rows that *replace* the scattered risk text. No scalability or security sub-lists | Helps the oral. Scale is a non-goal, and security is already covered by §7 and the NFRs |
| No-Blaze fallback for orders (CR1 a/b/c, Z-M3) | **Write the decision down, build nothing.** Option (c) plus a named degraded plan | See Major 1 |
| Full card-payment state machine (CR3) | **Reject the full version.** Add only the `paymentIntentId` field | Dropping the timeout and `failed` removes most of CR3 (Major 2) |
| Cancel the Stripe intent on timeout | **Reject** | No timeout, so nothing to cancel |
| Offline writes with `hasPendingWrites` or timeouts (CR4) | **Reject.** Disable actions from `isOffline` only | Major 3 |
| `placeOrder` request ID (CR N3) | **Reject** | The button is disabled while loading. A retry after a timeout during a demo isn't worth a new concept |
| Stripe `idempotencyKey` | **Remove** | The stored `paymentIntentId` does the same job |
| Notification tag scheme (Z-M5, CR2) | **Keep, smallest form:** one app-side notification ID. No timer | Major 4 |
| Fourth tap path (`getNotificationAppLaunchDetails`) | **Reject.** Note it as a known limitation | No demo step needs it, and it adds a fourth source to the router |
| `locale` per token, one multicast per locale (Z-M6) | **Reject.** Use a one-line fix instead | Major 5 |
| `expectedTotalMillimes` (Z-M7) | **Reject.** Keep the rest of Z-M7 (cart = `(mealId, qty)`) | The gap left is seconds long, and the server returns the real total |
| AI failure table (CR8) | **Apply Z-M10 first, then write one sentence** | — |
| Custom-claims alternative (CR N8) | **Reject** | There are already too many alternatives (Nit 6) |
| Block logout while offline (CR N4) | **Reject** | Account switching in the demo happens online |
| Venue Wi-Fi / battery managers / TheMealDB down | **Keep, as pre-demo checks in `docs/DEMO_SCRIPT.md`** | These are procedures, not architecture |
| M0 deploys a Firestore trigger + callable in europe-west1 against eur3 (CR11) | **Keep** | One extra step in the spike, and the Firestore location can never be changed |
| Checklist summary near the Overview (C1) | **Forward link only** | A third copy of the checklist would drift from the other two |
| Release signing (CR N9) | **Already done** | L692 already says it |

---

## B. Conflicts between Stage 5 removals and Stage 6/7 additions

1. **Blaze fallback (a) vs Z-M1.** Fallback (a) needs a flag, and Z-M1 removes flags. Fallback (b) adds a second pipeline and a service-account key on a laptop. → Use (c) plus a written plan.
2. **CR3 vs Z-M2.** The cancel-on-Stripe rule, the `failed` blocking problem and the "final states only" rule exist *because of* the timeout. → Drop the timeout.
3. **CR10 / CR4 / C15 vs Z-M1.** If the git tag is the rollback, the removal steps and the stub aren't needed. → Remove the claim instead of documenting it further.
4. **CR2's fourth tap path vs Z-M4's single-owner router.** → Reject the fourth path.
5. **Z-M6's per-token locale is itself an addition.** → Use the one-line fix (Major 5).
6. **CR8 vs Z-M10.** → Simplify the AI first. The failure "table" then becomes one line.
7. **CR1's table vs the existing risk text** (L31–32, L81–87, L608–611, L653–656). → The table replaces L653–656. The Problem keeps one-line pointers.
8. **CR N2 (`/admin/orders` tap target) vs Z-M8.** → Remove the admin push, and the finding goes away.

---

## C. Findings

### Major 1. Blaze refusal needs a written decision, not a built fallback
- **Where:** The Problem #2 and #4 (L27–32); §7 orders create = nobody (L335); Alt G (L525–529, "never fails because of billing" at L527); "What counts as M0 failed" (L653–656)
- **Why:**
  - Blaze is checked on day 0 of M0, so building (a) or (b) pays for a contingency that is settled before it matters.
  - Without Blaze, the server push, AI and Stripe all go anyway, so a client-side order fallback alone doesn't save G3.
  - G5 ("clients can't change prices") is a goal this design set for itself. The teacher doesn't require it. So Alternative B is an acceptable no-Blaze mode.
- **Change:** Replace the escalation at L656 with one paragraph:
  > If Blaze is refused in M0: (1) retry with another team member's card or ask the teacher (new Open Question); (2) otherwise use Alternative B: client-written orders with shape-checking rules and a stated price weakness. G5 is downgraded. The "in-app action" notification becomes the local notification (Q2), and background/tap-to-open is shown with Firebase console test messages. AI and Stripe are dropped.

  Also fix L527: the local notification depends on billing, because it runs after `placeOrder`.

### Major 2. Shrink the card-payment state machine instead of extending it
- **Where:** CUJ 8 (L160–168); §6 orders/payments (L313–314, L319–321); §8 confirmPayment (L349); card flow (L397–419); `PENDING_TIMEOUT_MIN` (L1145); steps 8.1–8.4 (L1376–1402); `activeOrders` (L1073)
- **Why:** There are three overlapping recovery paths. The timeout causes CR3(b) and most of CR3(c), and `confirmPendingPayments` causes C5.
- **Change:**
  - `paymentStatus` becomes `none | pending | paid`. **Remove** `failed`, the timeout, `PENDING_TIMEOUT_MIN`, `confirmPendingPayments`, `payment_recovery.dart` and the timeout test.
  - **Add `orders.paymentIntentId`.** This fixes a real bug: without it, `confirmPayment` can't find the intent after the app is killed. `createPaymentIntent` returns the stored intent if there is one. Remove `idempotencyKey`.
  - **Cancelled or declined sheet:** the order stays `pending` and the cart is cleared, because the order holds the items. The user lands on the tracking screen, which shows "Awaiting payment" and a **Pay now** button. Pay now calls `confirmPayment` first and opens the sheet only if the order isn't paid yet. This also covers "app killed mid-payment". CUJ 8 L168 becomes "checked when the customer opens the order or taps Pay now".
  - Write `payments/{piId}` only on success.
  - If TND: require `priceMillimes % 10 == 0` in the seed and in the price validator, and drop the hidden rounding at L1378.
- **Effect:** §8 has five functions again, which matches Alt L. This closes C4, C5, CR3 and Z-M2.

### Major 3. Bonus isolation: the git tag is the only mechanism, and connectivity moves to `core`
- **Where:** G7 (L61); §3 tree and rules (L224–263); L447; flags (L758); steps 1.5 and 1.6 (L796–806); L1088; step 6.2 stub (L1324–1330); removal steps (L1334, L1410); L1447
- **Why:** The `mandatory-only` tag already guarantees G7. The flags, `AppModules`, the decorator chosen by the registry, the stub and the removal READMEs are extra. They cause the stub crossing the `features/` → `bonus/` boundary (C15, CR4) and the unlisted edit points (CR10). A forgotten `--dart-define` hides a bonus without any error.
- **Change:**
  - Tag after each milestone: `mandatory-only`, `with-offline`, `with-ai`. Rolling back means checking out the last good tag.
  - Drop the flags, `AppModules`, the stub and the removal steps. Wire bonuses directly.
  - Move `ConnectivityService` and `OfflineBanner` into `core`. `connectivity_plus` is already pinned in M0, and the banner also helps the mandatory error-handling requirement.
  - Disable checkout, AI and admin edits from `isOffline` only. Delete "a failed call is the real signal".
  - Rewrite G7: the tag is the rollback, and the `card` enum and `paymentStatus` are part of the core.
- **Effect:** Closes Z-M1, CR4, CR10 and the stub part of C15 by removing things.

### Major 4. Duplicate "order received": one notification ID, no timer
- **Where:** Q2 (L84); CUJ 3 (L120); L371–374; L385; Alt G (L529); L1079; L1214; L1219; L1246
- **Why:** The duplicate happens in the foreground. There, the server push is shown *by the app itself* through `flutter_local_notifications` (L1214), so the app controls both notifications and the server needs no change.
- **Change:**
  - Every local notification uses one ID derived from `(orderId, status)`, so the second replaces the first.
  - Show the checkout notification only for cash orders, or after a card payment returns `paid`.
  - Fix L385: the message is a notification block plus data `{type, orderId, status}`.
  - G3 is checked by CUJ 4: a status change while the customer's app is in the background or closed, which only FCM can deliver.

### Major 5. Wrong push language: a one-line fix
- **Where:** `users.locale` (L310); `setLocale` (L878); `registerToken` (L1217); fallback to French (L1239); CUJ 4 (L129)
- **Why:** The bug is real and visible in CUJ 4: a user who chose Arabic before login gets French pushes. Z-M6 instead adds per-locale grouping for a case (one account, two phones, two languages) that won't appear in the demo.
- **Change:** `registerToken(uid)` also writes `users/{uid}.locale` from `SettingsProvider`. It already runs at login and on token refresh. Keep `users.locale` as the only field.

### Major 6. Apply the Stage 5 removals before the Stage 6/7 additions
- **Where:**
  - `notifyResult` (L313, L347, L1234, L1248)
  - admin push (L347, L374, L513–517, L1224, L1229–1232, L1245)
  - `aiUsage` and the keyword engine (L315, L337, L1343, L1347)
  - the `runGuarded` mixin (L860–862)
  - the cart's price copy (L299, L442, L1020, L1030, L1039, L1075)
- **Why:** Several Stage 6/7 findings exist only because of Z-M7 to Z-M10:
  - CR8 and CR N6 come from the AI rate limit and keyword engine;
  - C13 and part of CR2 come from `notifyResult`;
  - CR N2 comes from the admin push;
  - CR N5 comes from the cart's price copy.

  Fixing them in place would add tests and documentation to code that should be deleted.
- **Change:** In the resolve step, apply Z-M7 (without `expectedTotalMillimes`), Z-M8, Z-M9, Z-M10 and Z-M11 first. Then re-check which Stage 6/7 findings are still open.

---

## Nits

| # | Finding | Where | Change |
| --- | --- | --- | --- |
| N1 | Index `orders(status ==, createdAt desc)` is used by no query | L323–326, L1115, L1177 | Remove it |
| N2 | The recipe cache has a 7-day expiry, `isStale` and `fetched_at` for data that never changes | §11 (L441), L1030, L1322 | Try the network, save on success, read the cache on failure. Drop the expiry |
| N3 | The seed script has merge rules, `--force` and `--dry-run` for a one-time seed | 3.27 (L1197–1202) | Create a meal only if it's missing. Drop the options |
| N4 | The "once per order" interstitial tracking is already guaranteed by navigation | §12 (L464), L1098, L1265 | "Show the preloaded interstitial when the confirmation screen closes" |
| N5 | A separate AI region constant for a question M0 answers first | L179, L811, L1145, L643, L1369 | One `REGION`, and add the AI region only if M0 fails. Merge with Z-N7 and drop Alt P. **This reverses your decision; see the assistant's notes** |
| N6 | 17 full alternatives are a lot for students to study | L487–589 | Keep full write-ups for B, C, D, F, G, K and Q. Turn the others into a one-line "also rejected" list. Don't add custom claims |
| N7 | The checkout note is collected but never stored | L1087 | Remove the field |
| N8 | The Risks table must replace the existing risk text, not copy it | L31–32, L81–87, L608–611, L653–656 | At most 10 rows (toolchain, Blaze, Stripe/TND, SHA-1, Gemini, FCM on demo day, TheMealDB down, deadline), each with a "checked in" milestone. It replaces L653–656 |
| N9 | The `PaymentGateway` interface is optional once the registry is gone | 3.6 (L1057–1061), L418 | Your choice: an `if` in checkout, or keep the interface as a talking point for the oral |

---

## D. Smallest change set that fixes the real risks

1. **Blaze:** add the no-Blaze paragraph and correct L527.
2. **Payment:**
   - remove the timeout, `failed`, `confirmPendingPayments`, `payment_recovery.dart` and `idempotencyKey`;
   - add `orders.paymentIntentId` and a **Pay now** button that confirms first;
   - write the payment document only on success;
   - if TND, require multiples of 10 millimes.
3. **Isolation:**
   - one tag per milestone;
   - drop the flags, `AppModules`, the stub and the removal steps;
   - move connectivity into `core`, and disable actions from `isOffline` only.
4. **Notifications:**
   - one local ID per `(orderId, status)`;
   - checkout notification only for cash or paid orders;
   - fix the payload wording;
   - `registerToken` writes `users.locale`;
   - NotificationRouter is the single owner (Z-M4).
5. **Stage 5 removals first:** Z-M7 (without `expectedTotalMillimes`), Z-M8, Z-M9, Z-M10, Z-M11.
6. **Documentation only:**
   - a lean Risks table that replaces L653–656;
   - demo-day FCM checks in `DEMO_SCRIPT.md`;
   - a forward link to the traceability table;
   - the europe-west1 / eur3 trigger check in M0;
   - the wording fixes from CR5, CR6, CR9, CR12 and C6.
7. **Nits N1–N7 and N9.**

**Explicitly not adopted:**
- `orderRequests` queue or laptop worker
- client-order flag
- cancel-on-Stripe
- full payment transition table
- `placeOrder` request ID
- server notification tag or timer
- fourth tap path
- per-token locale
- `expectedTotalMillimes`
- `hasPendingWrites` or write timeouts
- custom-claims alternative
- scalability and security sub-lists

**Net effect, according to the reviewer:** about 8 files and functions, 1 collection, 1 index and 4 config constants are removed, while 1 field and 1 button are added. About 20 open findings from Stages 5–7 are closed or reduced.
