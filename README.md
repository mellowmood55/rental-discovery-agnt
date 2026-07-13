# NyumbaFind

Nairobi-only rental apartment discovery. Browse vacant units with real media and contact verified landlords or caretakers directly — no agencies.

## Stack

- Flutter (mobile-first)
- Supabase (Auth, Postgres, Storage)

## Setup

1. Create a Supabase project and apply migrations in `supabase/migrations`.
2. Copy `.env.example` to `.env` and set `SUPABASE_URL` and `SUPABASE_ANON_KEY`.
3. Enable Phone Auth in Supabase Auth settings.
4. `flutter pub get` then `flutter run`.

## Roles

- **Seeker** — browse, favorite, contact, report
- **Landlord** — own properties and units, invite caretakers
- **Caretaker** — manage assigned properties only (via invite)

Agencies are not supported.
