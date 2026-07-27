# Data Safety (Play) & App Privacy (Apple) — DRAFT answers

> These reflect what the app currently collects. Re-check before submitting and
> after adding analytics/ads. Data is sent only to your own backend + payment
> gateway (Razorpay); no data is sold.

## Data the app collects / uses
| Data | Collected | Purpose | Linked to user | Shared |
|------|-----------|---------|----------------|--------|
| Name | Yes | Account, delivery | Yes | No |
| Email address | Yes | Account, order emails | Yes | No |
| Phone number | Yes | Account (OTP), delivery | Yes | No |
| Physical address | Yes | Order delivery | Yes | No |
| Purchase / order history | Yes | App functionality | Yes | No |
| Payment info | **Not stored by the app** | Handled by Razorpay | — | Processed by Razorpay |
| Device identifiers (FCM token) | Yes (when push enabled) | Notifications | Yes | No |
| Location | Only if you enable the location-prefill feature | Address entry | Yes | No |
| Crash / analytics | No (none integrated yet) | — | — | — |

## Play "Data safety" form
- Does your app collect or share user data? **Yes, collects; does not share** with
  third parties (Razorpay is a payment processor, not a data recipient for ads).
- Is data encrypted in transit? **Yes** (HTTPS).
- Can users request deletion? **Yes** — via the in-app "Delete account" flow
  ([ADD if not yet built]) and/or `[SUPPORT_EMAIL]`.
- Data types: Personal info (name, email, phone, address), Financial info
  (purchase history; payment handled by processor), App activity (order history),
  Device IDs (push token).

## Apple "App Privacy"
- Data used to track you: **None**.
- Data linked to you: Contact info (name, email, phone, address), Purchases
  (order history), Identifiers (push token), Location (only if enabled).
- Data not linked to you: **None**.

## Notes to finalize
- Host the Privacy Policy (`privacy-policy.md`) + Terms (`terms-of-service.md`) at
  public URLs and link them in both stores.
- If you later add analytics (e.g., Firebase Analytics) or ads, update both forms.
