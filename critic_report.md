# Stage 7: Critic Review (round 1)

**Target:** `docs/designs/food-ordering-app.md`, FeatureRange lines 1–629
**Context given to reviewers:** `docs/REQUIREMENTS.md`, `concepts_brief.md`
**Standard:** `feature-spec-standard` (design and structural reviewers); persona rules (style reviewer)
**Date:** 2026-12-03

## Reviewer Status

| Reviewer | Status | Verdict | Raw counts |
| --- | --- | --- | --- |
| `egm-design` | completed | Needs revision | 0 Blocker, 5 Major, 11 Nit |
| `egm-structural` | completed | Not ready | 1 Blocker, 2 Major, 8 Nit |
| `egm-style` | completed | Revise before approval | 0 Blocker, 10 Major, 22 Nit |

After merging duplicates: **1 Blocker, 12 Major, 22 Nit**.

The "Also in" column links each finding to the same finding in earlier reports. Stage 5 is [zoom_out_report.md](zoom_out_report.md) (Z) and Stage 6 is [comprehension_report.md](comprehension_report.md) (C). A finding raised in several stages is one fix.

What the reviewers say already works:
- The mandatory checklist is fully covered (15 non-bonus screens, all menus, forms, i18n and RTL, theme, ads, REST, animations).
- Goals and Open Questions use consistent IDs.
- All 8 CUJs use the same Given / When / Then layout.
- All 17 alternatives have Pros / Cons / Reason.
- Headings, fences, tables and both relative links are valid.

---

## 🔴 Blocker

### CR1. No Risks & Mitigations section, and the Blaze billing risk has no mitigation
- **IDs:** structural-1-1 (Blocker), design-1-1 (Major), design-1-2 (Major)
- **Also in:** Z-M3
- **Where:** whole spec. The risks are spread over The Problem (L22–33), Open Questions (L81–87), L179, L181, Alt G (L527–529) and the NFRs (L593–611).
- **Problem:** The standard requires the spec to name its failure modes and say how each is mitigated. The brief paired every risk with an answer; the spec dropped that structure. As a result, several risks have no mitigation:
  - **Blaze refused.** Clients can never create orders (L335), so without Blaze there is no `placeOrder`. That stops ordering, the admin flow, CUJ 3, CUJ 4 and G3. Alt G says the local fallback "never fails because of billing" (L527), but it runs *after* `placeOrder` returns, so the claim is false. G7 hides the fact that the backend is a mandatory single point of failure.
  - **Venue Wi-Fi blocks FCM** (ports 5228–5230). Pushes would silently never arrive.
  - **Phone battery managers** (Xiaomi, Huawei, some Samsung builds) hold back pushes to apps that were swiped away or force-stopped. G3 promises delivery "when the app is closed".
  - **TheMealDB is down** during the demo of the mandatory build. The recipe cache only arrives with bonus B1.
  - **Function cold start or quota** problems during the demo.
  - **Scalability limits** are never stated.
- **Recommendation:** Add `## Risks & Mitigations` after Alternatives. Use a table with the columns risk / impact / mitigation / fallback / checked in (milestone). Cover at least:
  - the Flutter 3.16 toolchain;
  - Blaze refused (decide the fallback, see below);
  - Stripe country and TND support;
  - the Google Sign-In SHA-1;
  - Gemini region and billing;
  - FCM on demo day (demo on mobile data or a hotspot, whitelist the app from battery optimisation, "closed" means swiped away and not force-stopped);
  - TheMealDB down (the error state is the accepted degraded mode);
  - the unknown deadline.

  Add short sub-lists for security (point to section 7) and limits (one restaurant, about 40 meals, demo-scale quotas).
- **Blaze fallback, a decision for you.** Reviewers offered three options:
  - (a) a client-written order behind a flag, with rules that check its shape, and the known weakness that the client sets the total, stated openly (design);
  - (b) an `orderRequests` queue processed by a trigger, or by a Node script on a laptop (inventive catalyst, Stage 5);
  - (c) state plainly that Blaze refusal is an accepted fatal risk, and add an Open Question: ask the teacher, or use another student's card.

  Whichever you pick, fix the Alt G wording.

---

## 🟡 Major

### CR2. Two "order received" notifications, and the push payload is described two ways
- **IDs:** design-1-3, style-1-2
- **Also in:** Z-M5, C3, C13
- **Where:** L52, L84, L120, L347, L371, L374, L382–388, L385, L529
- **Problem:**
  - The local "fallback" notification fires on every order, and the server push "received" fires too. In the demo that gives two notifications, and the teacher can't tell whether FCM worked. That undermines Q2 and G3.
  - The words "fallback" and "backup" describe behaviour the design doesn't have.
  - L385 calls the foreground push a "data message". A data-only message would not show in the background, and `getInitialMessage` / `onMessageOpenedApp` would not fire, which breaks G3. Plan L1246 actually sends a notification block.
  - The list of tap paths leaves out a cold-start tap on a *local* notification (`getNotificationAppLaunchDetails`).
  - For card orders, it's unclear whether the local notification fires before payment.
- **Recommendation:**
  - Specify the payload as notification + data `{type, orderId, status}` with a channel ID.
  - Give the local notification and the push the same Android notification tag, so the second replaces the first, or show the local one only if no push arrives within N seconds.
  - Card orders get no local notification until they are paid.
  - Add the fourth tap path.
  - Say which notification G3 checks.

### CR3. The card-payment state machine is under-specified, and a paid order can end up failed
- **ID:** design-1-4
- **Also in:** Z-M2, C4, C5
- **Where:** L86, L165–168, L313–314, L319–321, L348–349, L397–419
- **Problem:**
  - (a) `orders` has no `paymentIntentId`, so `confirmPayment({orderId})` can't reliably find the intent.
  - (b) The 30-minute rule marks an order `failed` without cancelling the PaymentIntent, so the intent can still succeed afterwards: the customer is charged and the order is hidden.
  - (c) `payments.status` doesn't map to Stripe's states. A declined or dismissed sheet leaves the intent in `requires_payment_method`, which is not final. Writing "failed" at that point can block a later retry from being recorded, and an order marked `failed` blocks `createPaymentIntent`.
  - (d) Stripe requires the last digit of TND amounts to be 0, and `priceMillimes` doesn't guarantee that. The EUR conversion and the amount check are not specified.
  - The cancelled and declined path (cart state, the screen the user lands on, the Retry mechanism) is not described anywhere.
- **Recommendation:**
  - Store `paymentIntentId` on the order, and have `createPaymentIntent` reuse an open intent.
  - Write `payments/{piId}` only for final states.
  - Define the `paymentStatus` transitions, including declined → stays `pending` with retry allowed.
  - Require `priceMillimes % 10 == 0`.
  - For the timeout, choose one: drop it (Stage 5 zoom-out), or cancel on Stripe first and treat a failed cancel as "paid" (design and catalyst).

### CR4. Offline "disabled" actions contradict the stated detection method
- **ID:** design-1-5
- **Also in:** Z-M1 (offline stub), C15
- **Where:** L63, L149, L207–210, L447–448
- **Problem:** L447 says a failed call is "the real signal" for being offline. But Firestore doesn't fail writes offline: it queues them, and the awaited future never completes. So:
  - an admin who is offline sees a spinner that never ends;
  - a queued status write can later be rejected by the "one step forward" rule with no feedback;
  - CUJ 6's "admin edits disabled with a message" can't be met.

  Plan L1329 reads `isOffline` instead, so the spec and plan disagree. The stub in the mandatory build always reports online.
- **Recommendation:** Disable actions from `isOffline`. Don't await server acknowledgement on admin writes (or use a timeout or `hasPendingWrites`). State the stub's limitation, and say where the stub lives without breaking the `features/` → `bonus/` rule.

### CR5. The sqflite cart and `meal_details` are called both mandatory and bonus
- **IDs:** style-1-5, structural-1-8, design-1-N3
- **Also in:** C2, C7
- **Where:** L18, L61, L227, L435, L445, L1030 (plan), L1443
- **Problem:**
  - L445 calls sqflite a mandatory dependency, then says it is "shown as part of the local-database bonus".
  - L227 says `meal_details` is "added by B1", but the plan creates it in M3 at `version: 1`.
  - Section 11 is titled "Offline (bonus)".
  - "B1" is never defined in this range.
  - The note "(decided by author during reconciliation)" is process residue.
- **Recommendation:**
  - Use one framing: the cart is mandatory code that also serves as evidence for the bonus, and B1 adds the recipe cache, the banner and the disabled actions.
  - Align L227 with the plan.
  - Retitle section 11 as "Local storage and offline (bonus)".
  - Define B1/B2/B3 in G8.
  - Remove the process note.

### CR6. "Option A" is undefined, and the region alternatives are inconsistent
- **IDs:** style-1-6, structural-1-3
- **Also in:** C6, Z-N7
- **Where:** L177–179, L573–583
- **Problem:**
  - "Risk accepted with option A" points nowhere, and readers will confuse it with Alternative A (the TheMealDB menu).
  - Alt P's title says "single European region", its Cons say "two regions", and its reason says the author "chose the multi-region option".
  - The chosen configuration is never stated next to O and P.
  - The brief's single region constant became two constants without the change being stated.
- **Recommendation:**
  - Write the decision itself: "eur3 Firestore + europe-west1 Functions; `aiSuggest` can move to us-central1 via `AI_REGION`".
  - Retitle P so it names its Firestore location and its Functions regions.

### CR7. "Rejected by author" on every alternative isn't backed by the brief
- **IDs:** style-1-9, structural-1-2
- **Where:** L177–178, every Reason for Rejection (L493–589), L445
- **Problem:** The brief records only A, H, L and N as rejected by the author; the rest were "delegated to Claude by the author". Labelling all 17 as the author's overstates the author's involvement. Q3 (how authorship is assessed) makes this sensitive. Alt P's reason gives a preference with no trade-off.
- **Recommendation:** Drop the prefix and lead with the trade-off. Where the author's choice really decided it (A, H, L, N, O, P and the region), say so and link the brief's section.

### CR8. The AI assistant's failure behaviour and result count disagree between sections
- **ID:** style-1-8
- **Where:** L64, L156–158, L350, L607
- **Problem:**
  - CUJ 7 says that on failure the keyword fallback still suggests meals.
  - L607 says a timeout gives an error with Retry.
  - L350 covers only a Gemini error or timeout, not a failure of the callable itself.
  - G8 and CUJ 7 promise "1–3 meals", but the contract allows zero.
  - "About 15 seconds" sits next to an exact 12 s timeout.
- **Recommendation:** Write one small failure table (Gemini fails / callable fails / zero matches → what the user sees) and make L64, L156–158, L350 and L607 match it. Simplifying the fallback (Z-M10) makes this table shorter.

### CR9. "Anything involving money goes through Cloud Functions" contradicts the admin's direct price writes
- **ID:** style-1-3
- **Where:** L210, L212, L334, L340
- **Recommendation:** Narrow the claim: "Order creation, totals and payment state are written only by Cloud Functions; admin price and availability edits are direct writes guarded by rules."

### CR10. The "remove a bonus" claim leaves out edits outside the bonus folder
- **ID:** style-1-4
- **Also in:** Z-M1
- **Where:** L61, L263
- **Problem:** Removing a bonus also touches `app_database.dart` and the ARB strings. G7's "that build" points to the tagged build, which has no bonus code anyway.
- **Recommendation:** List every edit point, and reword G7. The Stage 5 choice of one isolation mechanism decides the final wording.

### CR11. Latency, resilience and free-tier claims have no source
- **IDs:** style-1-7, style-1-10, design-1-N10, design-1-N4
- **Where:** L177, L178, L353, L533, L535, L576, L581, L582
- **Problem:**
  - "Lowest latency from Tunisia", "about 150 ms", "low latency" and "less resilient" are not measured.
  - "Same region family as eur3" is not a Google Cloud term, and nobody has checked it for Firestore 2nd-gen triggers.
  - "Recommended by default for new AI features" has no source.
  - "The free tier covers a student demo" is stated as fact, while Q6 is still open.
- **Recommendation:**
  - Calibrate the wording, for example "lower than US regions (not measured)" and "intended to stay on the free tier; verified in M0 (Q6)".
  - Remove the recommendation sentence.
  - Make the M0 smoke test deploy a Firestore `onDocumentWritten` trigger and a callable in europe-west1 against the eur3 database. The Firestore location can't be changed later.

### CR12. "Each goal can be checked during the demo" is not true for all goals
- **ID:** style-1-1
- **Where:** L48, L50–67
- **Problem:** G4 (inspect the APK or repo), G5 (emulator rules tests), G7 (tag and README), G9 (READMEs) and G10 (M0 build) are not demo steps.
- **Recommendation:** "Each goal has a stated check (demo step, emulator test or repo artifact)", or label each goal with its check.

### CR13. The NFRs and the closing sections are out of order and at the wrong heading level
- **IDs:** structural-1-5, structural-1-6 (Nits, grouped here because they share one fix together with CR1)
- **Where:** L591–628
- **Recommendation:** Move the NFRs to just after Non-Goals or just after the Technical Plan. Put Risks & Mitigations after Alternatives. Make Additional Resources and Future Improvements H2s. Use horizontal rules consistently or drop them.

---

## 🟢 Nits

| # | Finding | Where | IDs / also in | Fix |
| --- | --- | --- | --- | --- |
| N1 | Q4 is missing from the Open Questions; Q3 has no owner | L81–87 | structural-1-4, design-1-N1, style-1-N5; Z-N6, C8 | Keep Q4 marked "Resolved: region → see Alternatives O/P", or renumber. Give every question an owner |
| N2 | `/payment-result` is undefined; `/admin/meal-edit` can't be reached from any screen; the Drawer's "About" entry has no screen; the `new_order` target `/admin/orders` is missing from the tap targets | L272, L281–290, L415 | structural-1-7, style-1-N17, design-1-N2; Z-N4, C14 | Remove `/payment-result`. Show the admin meals list. Define or drop About. Remove `new_order` if Z-M8 is applied |
| N3 | `placeOrder` has no idempotency key, so a double tap or a retry after a timeout creates duplicate orders | L346 | design-1-N6 | Use a client-generated request ID as the order document ID |
| N4 | Logout doesn't say what happens when `deleteToken()` fails offline, so the next user on the phone could get the old user's pushes | L395 | design-1-N7 | Delete the token document first, and block or warn on logout while offline |
| N5 | The cart price can be stale after an admin edit; the `failed-precondition` UI is not specified | L299, L346 | design-1-N5; Z-M7 | Apply Z-M7: derive prices from `MenuProvider`. Specify the SnackBar |
| N6 | A budget alert doesn't cap spend; new accounts bypass the AI rate limit | L602–604 | design-1-N8; Z-M10 | Accept it explicitly, or drop the limiter (Z-M10) |
| N7 | The AI region fallback is triggered by only one error string; free-tier prompts may be used by Google | L179, Q6 | design-1-N9 | Broaden the trigger to quota and 429 errors. Mention the data use in the oral |
| N8 | Firebase Auth custom claims for the admin role is not evaluated as an alternative | Alternatives | design-1-N10 | Add it, rejected because setting claims needs the Admin SDK and the course doesn't cover it |
| N9 | The release APK signing key and its SHA-1 registration are not stated | L599–600, G10 | design-1-N11 | State that release is signed with the shared debug keystore |
| N10 | The section 9 flows are bold text, not headings; the AI flow has no diagram | L358–421 | structural-1-10 | Make them H4s. Add the AI sequence, or state that the numbered list replaces it |
| N11 | Resource references are not clickable | L617–619 | structural-1-11; style-1-N20 | Turn them into Markdown links |
| N12 | Bullet and numbering styles are mixed; "in one paragraph" introduces a list | throughout, L35 | structural-1-9, style-1-N3 | Use one style. Write "Proposed solution:" |
| N13 | Rhetorical framing ("The real goal is not a food app") and scare quotes around "their" | L24, L33 | style-1-N1, N4 | Use plain statements |
| N14 | "The old way of sending pushes" is vague | L28 | style-1-N2 | Name it: the legacy FCM HTTP API with a server key |
| N15 | "A clear error", "may show", "an animated step" are vague; `AnimatedOpacity` is not tied to any screen | L96, L122, L131, L482 | style-1-N6–N8 | Name the error content, the interstitial condition and the widget |
| N16 | Overclaims: "any demo phone", "current LTS runtime", "removes the version pins" | L180, L252, L624 | style-1-N9, N11, N21 | "Android 6.0+", pin the Node version, "changes the pins" |
| N17 | Informal wording: "whatever the spike proves", "the real signal", "clearly … doing", "no Gemini surprise" | L181, L447, L551, L583 | style-1-N10 | State each directly |
| N18 | "Makes repeated calls harmless" | L349 | style-1-N12 | "makes the write idempotent" |
| N19 | Ambiguous verbs in the tap flow: "clear the pending route", "dropped after login" | L387–388 | style-1-N13; Z-M4, C12 | Say "push the pending route". Say whether the target is kept or discarded |
| N20 | "About 10 document reads" hedges a fixed limit | L498 | style-1-N14 | Give the exact rules limit |
| N21 | Subjective pros and cons ("shows the REST requirement more", "believable", "weaker", "fewer build problems"); "sqflite is explicitly named" also applies to Hive | L491, L493, L540, L547, L569 | style-1-N15, N16 | State the concrete difference |
| N22 | G8's offline list leaves out the menu list that CUJ 6 includes; "short README", "a few unit tests", "working APK" are vague | L63, L66, L79, L145, L609 | style-1-N18, N19; Z-N6 | Make them match. Make them measurable |

---

## Decisions only you can make before the resolve step

1. **Blaze fallback** (CR1): (a) client-written orders behind a flag, (b) a request queue with a laptop worker, or (c) an accepted fatal risk plus a question for the teacher.
2. **Bonus isolation** (Z-M1, CR10): tag + folders only, or flags + tag.
3. **Unpaid card orders** (Z-M2, CR3): drop the timeout, or keep it with cancel-on-Stripe.
4. **Admin push** (Z-M8): remove it, or keep it.
