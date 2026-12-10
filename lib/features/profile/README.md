# Profile module (M1, student A)

The Profile tab (4th tab of the shell): shows the account e-mail and lets
the customer edit their name, phone and address, saved in `users/{uid}`.

## How it works

```text
users/{uid} ──► AuthProvider.user ──► ProfileScreen fills the 3 fields
                                       (once per uid)
[Save] ──► Form.validate() ──► AuthProvider.updateProfile(name, phone, address)
             │                    └─► users/{uid}  set(merge)  displayName, phone, address
             └─ error under the field       │
                                            ├─ ok    : SnackBar "saved", Drawer header updates
                                            └─ error : translated SnackBar (Msg)
```

- **What is shown:** the e-mail (read-only: it belongs to Firebase Auth),
  then the name, phone and address fields.
- **Validation** (`core/utils/validators.dart`, tested in
  `test/core/validators_test.dart`):
  - name: required;
  - phone: optional, but when filled must be a Tunisian number, 8 digits,
    optionally `+216`, spaces ignored (`Validators.tunisianPhone`);
  - address: optional, but when filled at least 10 characters
    (`Validators.address`).
  A small `optional()` wrapper in the screen skips the check when the
  field is empty, so the same validators as checkout are reused.
- **What is saved:** name and address trimmed, phone without spaces
  (`../auth/providers/auth_provider.dart`). The write only touches these
  three fields (`SetOptions(merge: true)`), so the rules accept it (`role`
  is never touched).
- **Fields filled once per user.** The profile may arrive after the first
  build (right after a sign-in), so the fields are filled in
  `didChangeDependencies` the first time a user is there, and not again,
  so typing is never overwritten by a rebuild.
- **The tab state survives.** The shell keeps the tab in an `IndexedStack`:
  text typed but not saved is still there after visiting another tab.
- **Used by checkout (M3):** phone and address prefill the checkout form;
  if the profile had none, checkout saves the ones typed there
  (`../orders/screens/checkout_screen.dart`).
- **Why no separate provider:** the profile is the `users/{uid}` document
  that `AuthProvider` already loads at sign-in (once, not a live stream);
  a second provider would hold a second copy of it.

## Files

| File | Role |
|---|---|
| `screens/profile_screen.dart` | The tab: e-mail, validated form, Save button with a spinner while saving |
| `../auth/providers/auth_provider.dart` | `user`, `updateProfile(displayName, phone, address)` |
| `../auth/services/auth_service.dart` | `updateProfile(uid, fields)` = `set(..., merge: true)` |
| `../auth/models/app_user.dart` | `AppUser` fields and `copyWith` |
| `../../core/utils/validators.dart` | `required`, `tunisianPhone`, `address` |
| `../shell/widgets/shell_scope.dart` | `shellAppBar`: Drawer button, title, theme toggle |

## Requirements covered

- **Validated form**: `screens/profile_screen.dart`, `:86`, `:93`.
- **Firestore write**: `../auth/services/auth_service.dart`.
- **Provider**: `context.watch<AuthProvider>()` (`screens/profile_screen.dart`).

## Likely questions

- **Why is the phone optional here but required at checkout?** A customer
  may browse without giving it; it is needed only to deliver.
- **Can a user change their e-mail here?** No, it is the Firebase Auth
  login; it is only displayed.
- **What stops someone from writing `role` with this form?** The app sends
  only three fields, and the rules refuse any change of `role`.

## Test it by hand

1. Sign in (customer account in `ACCOUNTS.md`) and open the Profile tab.
2. Empty the name and tap Save: "required" under the field.
3. Phone `123`: phone error. `+216 12345678`: accepted.
4. Address `Tunis`: too short. A full address: accepted.
5. Save: SnackBar, the Drawer header shows the new name, and
   `users/{uid}` in the console has `phone` without spaces.
6. Type in a field, go to another tab, come back: the text is still there.
