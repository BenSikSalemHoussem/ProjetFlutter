# Foodorder: accounts and passwords

Demo accounts of the app (Firebase project `foodorder-miniprojet`).
They hold no real data. **Private repository only**: if the repo ever becomes
public, delete these accounts (or change their passwords) first.

| Role | Email | Password | How to sign in |
| --- | --- | --- | --- |
| Customer | `client.demo@foodorder.test` | `Demoq4sc17nl7` | Login screen, email + password |
| Admin | `admin.demo@foodorder.test` | `Admin476d135e1e9` | Login screen, email + password; Drawer → Administration |

Your own Google account also works with "Continue with Google" (no password stored here).

## Managing accounts (laptop worker)

```bash
cd worker
npm run make-admin -- <email>                    # give an existing account the admin role
npm run make-admin -- <email> --create "<Name>"  # create a demo account (prints its password) + admin
npm run make-admin -- <email> --revoke           # back to customer
```

A new customer account can be created from the app's "Create an account" screen.
Same list, with creation dates: `docs/TEST_ACCOUNTS.md`.
