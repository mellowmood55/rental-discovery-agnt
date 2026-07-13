# NyumbaFind

Nairobi-only rental apartment discovery. Browse vacant units with real media and contact verified landlords or caretakers directly — no agencies.

## Stack

- Flutter (mobile-first)
- Supabase (Auth, Postgres, Storage)

## Setup

1. Create a Supabase project.
2. In the SQL editor (or via Supabase CLI), apply [`supabase/migrations/20260713120000_init_schema.sql`](supabase/migrations/20260713120000_init_schema.sql).
3. Enable **Phone** auth under Authentication → Providers.
4. Copy `.env.example` to `.env` and set:
   - `SUPABASE_URL`
   - `SUPABASE_ANON_KEY`
5. From the repo root:

```bash
flutter pub get
flutter run
```

## Roles

| Role | How you join | What you can do |
|------|----------------|-----------------|
| Seeker | Self-select at setup | Browse Nairobi units, favorite, Call/WhatsApp, report |
| Landlord | Self-select at setup | Create properties/units, upload media, invite caretakers |
| Caretaker | Landlord invite code only | Manage vacancy/media on assigned properties |

Agencies and brokers are not supported.

## Trust model

- Phone OTP verification for every account
- Units always belong to a landlord-owned property
- Caretakers are linked through invites + `property_caretakers` (enforced in RLS)
- Seekers only see verified landlord/caretaker contact numbers
