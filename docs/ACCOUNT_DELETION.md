# Account Deletion & Purchase Recovery Policy

This document describes how account deletion and Plus purchase recovery work for Niyata.

## What Is Deleted

When a user deletes their Niyata account:

1. Their `auth.users` authentication record is removed.
2. Their `public.profiles` row is removed via cascade.
3. Any `public.installations` rows linked to that user have `user_id` set to `NULL` so local installations are unlinked from the deleted identity.

## What Is Preserved for Ownership & Recovery

Deleting an account must never silently destroy legitimate purchase ownership or accounting records:

- Verified external payment records (once payment integration exists) will live in a separate purchase ledger keyed by external transaction ID rather than cascading directly from `auth.users`.
- Financial/tax records and refund audit trails are retained only as long as legally required and stripped of unnecessary personal fields where permitted.

## Recovery Expectations

- Before account deletion completes, the user must be informed that active Plus access attached to the deleted account will stop on that account unless recovered through verified proof of purchase.
- Self-service deletion will be backed by a dedicated server-side Edge Function (`account-delete`) requiring a valid user JWT and executing with `service_role` privileges.
- No destructive deletion runs automatically from the client until that backend endpoint is deployed and verified.
