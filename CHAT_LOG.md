# Chat log — NyumbaFind MVP

**Date:** 13 July 2026  
**Repo:** [mellowmood55/rental-discovery-agnt](https://github.com/mellowmood55/rental-discovery-agnt)  
**Branch:** `feat/mvp-foundation`

---

## 1. Product idea

User wanted an app for discovering rental apartments in Kenya that removes the need to pay agents who may waste time or con seekers. Core goals:

- Discover properties with **vacant units**
- See **visuals** of the unit
- **Contact** the landlord/caretaker directly

Initial guidance covered Kenya realities (mobile-first, M-PESA later, SMS/USSD as v2, estate-based Nairobi location, trust/verification as the moat).

---

## 2. Locked product decisions

| Decision | Choice |
|----------|--------|
| Stack | Flutter + Supabase |
| Geography | Nairobi only |
| Supply roles | Landlord + caretaker (caretaker linked under landlord for integrity) |
| Agencies | Banned for now |
| Monetization (MVP) | Free; no payments yet |

---

## 3. Trust model (recommended & implemented)

- Phone OTP for every account
- Only landlords create properties
- Caretakers join **only via landlord invite codes** (property-scoped)
- Units always belong to a landlord-owned property
- Seekers see verified landlord/caretaker numbers only
- Report flow for fake listings, pay-before-view, suspected agents

---

## 4. What was built

### Bootstrap

- Git init, `.gitignore`, `CHANGELOG.md`, `README.md`
- Feature branch `feat/mvp-foundation`
- Flutter project `nyumba_find` (NyumbaFind)

### Supabase

- Migration: `supabase/migrations/20260713120000_init_schema.sql`
- Tables: profiles, nairobi_estates, properties, units, unit_media, property_caretakers, caretaker_invites, favorites, listing_reports
- RLS + `accept_caretaker_invite` / `create_caretaker_invite` RPCs
- Public `unit-media` storage bucket policies
- Seeded Nairobi estates

### Flutter app surfaces

- **Auth:** phone OTP, role setup (seeker / landlord; caretaker via invite)
- **Seeker:** estate chips, bedroom/rent filters, unit cards, detail gallery, Call/WhatsApp, favorites, report
- **Landlord:** properties, units, vacancy toggle, media upload, invite codes
- **Caretaker:** accept invite, manage assigned units

### QA

- `flutter analyze` — clean
- Widget test — boots to phone auth when Supabase not configured

---

## 5. How to run

1. Apply the SQL migration in a Supabase project
2. Enable Phone auth
3. Copy `.env.example` → `.env` with `SUPABASE_URL` and `SUPABASE_ANON_KEY`
4. `flutter pub get` && `flutter run`

---

## 6. Explicit non-goals (MVP)

- Agency accounts
- Multi-county
- M-PESA / escrow / paid boosts
- USSD/SMS gateway (beyond OTP)

---

## 7. Commits on this branch

1. `chore: initial commit` — gitignore, changelog, readme  
2. `feat(mvp): add Nairobi rental discovery app with Supabase trust model` — full MVP  

---

*Saved from the Cursor planning/implementation chat that produced the NyumbaFind MVP.*
