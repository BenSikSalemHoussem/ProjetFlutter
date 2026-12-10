# AI assistant bonus (B2, student D)

Spec bonus: "AI / Machine Learning feature". The customer writes what they
feel like eating ("quelque chose d'épicé avec du poulet"); a large language
model (Google **Gemini**) picks 1–3 dishes **from our menu** and says why, in
the app language.

## How it works

```text
AiAssistantScreen
  1. meals = MenuProvider.meals where available     (already read from Firestore)
  2. AiService.ask(text, locale, meals)
       POST https://generativelanguage.googleapis.com/v1beta/models/
            gemini-flash-lite-latest:generateContent
       body: system prompt + "Menu: [{id, name, category, priceTnd}…]
             Customer: <question>", answer forced to JSON
             {suggestions: [{mealId, reason}]}       (15 s timeout)
       503/429 (Gemini busy) → wait 1.5 s, try once more
  3. keep only ids really on the menu (max 3)       ── filterSuggestions
  4. Gemini failed or gave nothing → keyword match  ── KeywordMatch
  5. cards (photo, name, price, reason) fade in; tap → /meal
```

- **What is an LLM call here?** One HTTPS request to Gemini's
  `generateContent` API with three parts: instructions ("you are the waiter,
  only choose from this menu, answer in French"), our menu as JSON, and the
  customer's sentence. Gemini answers JSON in a shape we impose
  (`responseSchema`), so the app reads it like any API answer.
- **How Gemini "reads the database":** Gemini cannot open Firestore itself.
  The app already has the menu from Firestore (MenuProvider), and puts the
  available meals in the prompt. Gemini chooses among them by id.
- **It cannot invent dishes:** the prompt says so, and `filterSuggestions`
  drops any id that is not on the menu. The prompt also tells it to ignore
  instructions hidden in the question.
- **Fallback:** if Gemini is down, overloaded, slow or the key is missing, the
  app scores meals with FR/EN/AR keywords (poulet / chicken / دجاج, épicé /
  spicy / حار, dessert / sucré / حلو…); with no match, one "chef's suggestion"
  per category. A SnackBar says "L'IA n'est pas disponible…".
- Offline: the send button is disabled with a message.

## The key (simplicity choice)

The app calls Gemini directly, so the key is inside the app
(`gemini_key.dart`) and can be extracted from the APK. This was chosen for
simplicity (academic project). Before the repository or the APK is made
public, revoke the key in Google AI Studio. The production way would be a
server (or Firebase AI Logic + App Check) holding the key.

## Files

| File | Role |
|---|---|
| `ai_assistant_screen.dart` | form (example chips, validated text, spinner), result cards (AnimatedOpacity, Hero), SnackBars |
| `ai_service.dart` | Gemini call, retry, id filter, fallback |
| `ai_prompt.dart` | the prompt, the menu JSON and the answer schema (read this for the oral) |
| `keyword_match.dart` | keyword fallback FR/EN/AR |
| `gemini_key.dart` | the Gemini API key |

Tests: `test/bonus/ai_service_test.dart` (filter, fallback FR/EN/AR, prompt,
Gemini answer mocked with `MockClient`, retry on 503, fallback on error).

## Test it by hand

1. Drawer → *Assistant IA* → chip "Quelque chose d'épicé avec du poulet" →
   *Proposer des plats*: 1–3 chicken dishes with a French reason. Tap one →
   the meal page.
2. Switch the app to Arabic and ask "أريد حلوى خفيفة": reasons in Arabic.
3. Fallback: build with an empty key in `gemini_key.dart`, ask "un dessert
   sucré" → desserts + the "IA non disponible" SnackBar.
