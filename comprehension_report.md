### What this proposes

The document plans an Android-only Flutter app for one restaurant, built as a graded student project. Customers sign in, browse about 40 meals in 5 categories, fill a cart and pay cash (or, as a bonus, by Stripe test card). They follow the order's status and get a push notification at each change. An admin moves orders forward one status at a time and edits meal prices and availability. Firestore holds the data, protected by security rules. A small JavaScript Cloud Functions backend does everything that must be trusted: it computes order totals from server prices, sends the pushes, handles Stripe and runs a Gemini meal assistant. This keeps every secret out of the APK.

The work is laid out as milestones M0–M5. M0 is a one-day dependency spike on the fixed Flutter 3.16.2 toolchain. The mandatory build is tagged `mandatory-only` before three removable bonuses: B1 offline, B2 AI, B3 Stripe. The code is split into feature modules that line up with a 4-student oral exam, and a traceability table links each checklist item to its screen, file and demo step.

### How the existing system works, per this document

There is no existing app. The repo is greenfield: M0 creates it with `flutter create`, and `docs/REQUIREMENTS.md` and `README.md` already exist.

What does exist is the outside setting:
- a teacher's mandatory/bonus checklist;
- the course's conventions (Provider, `http`, `shared_preferences`, `sqflite`, Lottie), taken from the teacher's TP corrections;
- one machine running Flutter 3.16.2 that must not be upgraded.

The course never covered a backend. Google no longer allows sending pushes with only a key in the app, which is why a server is needed. Claude writes the code, and 3–4 students must each explain their own part.

---

# Stage 6: Comprehension Test report

**Target:** `docs/designs/food-ordering-app.md` (FeatureRange 1–629, DetailedRange 630–1458)
**Reviewer:** `egm-comprehension`. Status: completed. It read the design only, with no context files.
**Date:** 2026-12-03

**Verdict:** The document can be understood on its own. The reviewer could paraphrase every section, and terms specific to this design (millimes, M0, CUJ, Blaze, `mandatory-only`, `paymentStatus` vs `status`) are mostly defined inline. Result: **0 Blocker, 6 Major, 9 Nit.**

**Overlap with Stage 5:** C3 is the same as Stage 5 M5 (duplicate "order received" notification). C5 matches part of M2 (`confirmPendingPayments`). C12 matches part of M4 (signed-out tap). The `/payment-result` and Q4 nits also appeared in Stage 5. All other findings are new.

## Major findings

### C1. The mandatory checklist is never summarised, so several features appear with no reason given
- **Where:** Overview and Goals (L13–18, L46–67); CUJ 3 (L122); §12 Ads (L461–464); §14 (L476–485). The traceability table only appears at L1412–1443.
- **Problem:** The design is driven by `docs/REQUIREMENTS.md`, but its items are not listed until about 1,400 lines in. Until then, many choices have no stated reason:
  - The ads in CUJ 3 are not in the Overview or the architecture diagram.
  - Only one tab gets a nested Navigator.
  - FutureBuilder is used "visibly" in one place only.
  - Some phrases are quoted from the checklist without saying so.
- **Fix:** Add a short list of the mandatory and bonus items near the Overview, or a forward link to the traceability table.

### C2. Contradictory statements on whether the sqflite cart and the `meal_details` table are mandatory or bonus
- **Where:** L18, L227, L445, L1030, L1443; G7 (L61); L637
- **Problem:**
  - L227 says `meal_details` is "added by bonus B1", but L1030 creates it in M3.
  - L445 says the cart is mandatory but "shown as part of the local-database bonus", and the traceability table lists `cart_repository` under the bonus.
  - G7 and L637 say no bonus code exists before `mandatory-only`.

  So the reader can't tell what B1 actually adds.
- **Fix:** State plainly that the sqflite cart is mandatory code, and that it is also presented as evidence for the local-database bonus. List what B1 adds on top: the recipe cache and the offline banner. Pick one milestone for creating `meal_details`.

### C3. The "fallback" local notification is shown every time (same as Stage 5 M5)
- **Where:** Q2 (L84); sequence diagram (L371, L374); Alternative G (L529); checkout step 5 (L1079); `notifyDecision` (L1230)
- **Problem:** It is described as a backup for when the server push fails, yet it always fires. For cash orders the server also pushes "received", so the customer sees two notifications. For card orders, step 5 runs after `gateway.pay` whatever the outcome, so it is unclear whether a cancelled or failed payment still shows "order received".
- **Fix:** See Stage 5 M5: use a shared notification tag, and only fire the local notification once the order is created and, for card, once it is paid.

### C4. What happens when a card payment is cancelled or fails is not described
- **Where:** CUJ 8 (L160–168); checkout steps (L1074–1080); `stripe_gateway` step 5 (L1398); L319–321
- **Problem:** `checkout` clears the cart and moves on after `gateway.pay`, but `pay` can return cancelled or failed. Nothing explains:
  - how the user reaches the tracking screen;
  - whether the cart was already cleared;
  - what mechanism "Retry payment" uses.

  CUJ 8 covers only the success path and the app-killed path.
- **Fix:** Add a cancelled/failed path to CUJ 8 and to the checkout steps. Spell out the cart state, the screen the user lands on, and the call that the retry makes.

### C5. `confirmPendingPayments` is missing from the backend contract (part of Stage 5 M2)
- **Where:** §8 table (L344–350); diagram (L200–201); "five short functions" (L559); `functions/index.js` exports (L1151); L1385, L1402
- **Problem:** The feature section lists five functions, and says `confirmPayment` is the one called on app start. The detailed plan then adds `confirmPendingPayments()`, which appears in neither the table, the diagram nor the exports.
- **Fix:** Depends on the Stage 5 M2 decision. Either remove it, or add it everywhere and correct the function count.

### C6. Leftover references to the earlier decision process, two of which clash with names in this document
- **Where:** L179 "Risk accepted with option A"; L673 "(blocker B1)"; L445 "decided by author during reconciliation"
- **Problem:** "Option A" clashes with Alternative A, and "Blocker B1" clashes with Bonus B1. "Reconciliation" is never explained.
- **Fix:** Reword each one in plain terms, for example "region choice: eur3 + europe-west1" and "the AppCompat theme issue found in review".

## Nits

| # | Finding | Where | Fix |
| --- | --- | --- | --- |
| C7 | B1/B2/B3 are used before they are defined | L227, L445; defined at L649–651 | Assign the labels in G8 (L62) |
| C8 | Open Question Q4 is missing | L81–87 | Renumber |
| C9 | "TP", "Lab4", "TP5 (Dart 3.5+)" and `SeriesProvider` are not explained | L20, L216, L498, L546, L569, L862 | Say once that TP means lab exercise (*travaux pratiques*), and describe the pattern instead of naming the class |
| C10 | "Konnect sandbox", "Goldfish review", "EGM" and the first use of "FCM" are not explained | L86, L655, L616, L1458, L100 | Add short definitions or remove |
| C11 | Roles are never stated: Claude builds, the author decides, students A–D present | L3, L33, L635, L654 | Add one sentence near the header |
| C12 | "The target is dropped after login" can be read two ways and contradicts `flushPending` (part of Stage 5 M4) | L388 vs L1225, L903 | Say whether the target is kept or dropped |
| C13 | Push wording: the foreground message is called a "data message" but has a notification block. Writing `notifyResult` is said to "never re-trigger" the function, but it does trigger it | L385 vs L1246; L347, L1248 | Fix the wording (the Stage 5 M9 fix removes the second issue) |
| C14 | `/payment-result` has no definition | L285, L788 | Remove, or add it as a screen |
| C15 | Smaller inconsistencies (listed below) | L1087, L346, L313, L600, L1141, L1451, L79, L1452, L1330, L1090, L1378, L1382, L579 | Fix each |

Details for C15:
- The checkout form has an optional note, but neither `placeOrder` nor `orders` stores one.
- `.gitignore` mentions `*.keystore` and step 0.4, but step 0.14 ignores `*.jks`, and the keystore is step 0.11.
- The `flutter analyze` bar differs between L79 and L1452.
- `npm run test:rules` is not among the scripts listed in L1141.
- The offline stub has no stated location, and checkout reads `isOffline` across the `features/` → `bonus/` boundary.
- Rounding TND amounts to multiples of 10 millimes is not explained, and neither is how `confirmPayment`'s amount check handles the rounded value.
- Alternative P's title doesn't mention its single-region Firestore.
