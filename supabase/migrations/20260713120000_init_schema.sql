-- NyumbaFind MVP schema: Nairobi-only rentals, landlord + caretaker, no agencies.

create extension if not exists "pgcrypto";

create type public.user_role as enum ('seeker', 'landlord', 'caretaker');
create type public.vacancy_status as enum ('vacant', 'under_offer', 'taken');
create type public.water_type as enum ('council', 'borehole', 'both', 'other');
create type public.power_type as enum ('kplc_postpaid', 'prepaid', 'other');
create type public.media_type as enum ('image', 'video');
create type public.caretaker_link_status as enum ('active', 'revoked');
create type public.invite_status as enum ('pending', 'accepted', 'revoked', 'expired');
create type public.report_status as enum ('open', 'reviewed', 'dismissed');
create type public.report_reason as enum (
  'fake_listing',
  'already_taken',
  'wrong_photos',
  'asks_pay_before_view',
  'suspected_agent',
  'other'
);
create type public.primary_contact as enum ('landlord', 'caretaker');

-- Profiles -------------------------------------------------------------------
create table public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  phone text not null unique,
  full_name text not null default '',
  role public.user_role,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.nairobi_estates (
  id uuid primary key default gen_random_uuid(),
  name text not null unique,
  slug text not null unique,
  sort_order int not null default 0
);

create table public.properties (
  id uuid primary key default gen_random_uuid(),
  landlord_id uuid not null references public.profiles (id) on delete cascade,
  name text not null,
  estate_id uuid not null references public.nairobi_estates (id),
  landmark text not null default '',
  approx_lat double precision,
  approx_lng double precision,
  primary_contact public.primary_contact not null default 'landlord',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.units (
  id uuid primary key default gen_random_uuid(),
  property_id uuid not null references public.properties (id) on delete cascade,
  label text not null,
  bedrooms int not null check (bedrooms >= 0 and bedrooms <= 10),
  rent_kes int not null check (rent_kes > 0),
  deposit_months numeric(3, 1) not null default 1 check (deposit_months >= 0),
  water_type public.water_type not null default 'council',
  power_type public.power_type not null default 'prepaid',
  amenities jsonb not null default '[]'::jsonb,
  vacancy_status public.vacancy_status not null default 'vacant',
  vacancy_updated_at timestamptz not null default now(),
  description text not null default '',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (property_id, label)
);

create table public.unit_media (
  id uuid primary key default gen_random_uuid(),
  unit_id uuid not null references public.units (id) on delete cascade,
  storage_path text not null,
  media_type public.media_type not null default 'image',
  sort_order int not null default 0,
  created_at timestamptz not null default now()
);

create table public.property_caretakers (
  id uuid primary key default gen_random_uuid(),
  property_id uuid not null references public.properties (id) on delete cascade,
  caretaker_id uuid not null references public.profiles (id) on delete cascade,
  invited_by uuid not null references public.profiles (id),
  status public.caretaker_link_status not null default 'active',
  created_at timestamptz not null default now(),
  unique (property_id, caretaker_id)
);

create table public.caretaker_invites (
  id uuid primary key default gen_random_uuid(),
  code text not null unique,
  property_id uuid not null references public.properties (id) on delete cascade,
  invited_by uuid not null references public.profiles (id) on delete cascade,
  caretaker_phone text,
  status public.invite_status not null default 'pending',
  expires_at timestamptz not null default (now() + interval '7 days'),
  accepted_by uuid references public.profiles (id),
  created_at timestamptz not null default now()
);

create table public.favorites (
  seeker_id uuid not null references public.profiles (id) on delete cascade,
  unit_id uuid not null references public.units (id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (seeker_id, unit_id)
);

create table public.listing_reports (
  id uuid primary key default gen_random_uuid(),
  reporter_id uuid not null references public.profiles (id) on delete cascade,
  unit_id uuid not null references public.units (id) on delete cascade,
  reason public.report_reason not null,
  notes text not null default '',
  status public.report_status not null default 'open',
  created_at timestamptz not null default now()
);

create index units_vacancy_idx on public.units (vacancy_status, vacancy_updated_at desc);
create index units_property_idx on public.units (property_id);
create index properties_estate_idx on public.properties (estate_id);
create index properties_landlord_idx on public.properties (landlord_id);
create index unit_media_unit_idx on public.unit_media (unit_id, sort_order);
create index caretaker_invites_code_idx on public.caretaker_invites (code) where status = 'pending';

-- Seed Nairobi estates -------------------------------------------------------
insert into public.nairobi_estates (name, slug, sort_order) values
  ('Westlands', 'westlands', 1),
  ('Kilimani', 'kilimani', 2),
  ('Kileleshwa', 'kileleshwa', 3),
  ('Lavington', 'lavington', 4),
  ('Parklands', 'parklands', 5),
  ('South B', 'south-b', 6),
  ('South C', 'south-c', 7),
  ('Langata', 'langata', 8),
  ('Karen', 'karen', 9),
  ('Ngong Road', 'ngong-road', 10),
  ('Upper Hill', 'upper-hill', 11),
  ('CBD', 'cbd', 12),
  ('Eastleigh', 'eastleigh', 13),
  ('Embakasi', 'embakasi', 14),
  ('Pipeline', 'pipeline', 15),
  ('Donholm', 'donholm', 16),
  ('Buruburu', 'buruburu', 17),
  ('Umoja', 'umoja', 18),
  ('Kasarani', 'kasarani', 19),
  ('Roysambu', 'roysambu', 20),
  ('Zimmerman', 'zimmerman', 21),
  ('Githurai', 'githurai', 22),
  ('Kahawa', 'kahawa', 23),
  ('Ruiru', 'ruiru', 24),
  ('Syokimau', 'syokimau', 25),
  ('Mlolongo', 'mlolongo', 26),
  ('Kitengela', 'kitengela', 27),
  ('Rongai', 'rongai', 28),
  ('Ngong', 'ngong', 29),
  ('Kikuyu', 'kikuyu', 30),
  ('Kawangware', 'kawangware', 31),
  ('Kibera', 'kibera', 32),
  ('Mathare', 'mathare', 33),
  ('Huruma', 'huruma', 34),
  ('Dandora', 'dandora', 35),
  ('Kayole', 'kayole', 36),
  ('Komarock', 'komarock', 37),
  ('Fedha', 'fedha', 38),
  ('Imara Daima', 'imara-daima', 39),
  ('Athiriver', 'athiriver', 40);

-- Helpers --------------------------------------------------------------------
create or replace function public.set_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

create trigger profiles_updated_at before update on public.profiles
for each row execute function public.set_updated_at();

create trigger properties_updated_at before update on public.properties
for each row execute function public.set_updated_at();

create trigger units_updated_at before update on public.units
for each row execute function public.set_updated_at();

create or replace function public.touch_vacancy_updated_at()
returns trigger
language plpgsql
as $$
begin
  if new.vacancy_status is distinct from old.vacancy_status then
    new.vacancy_updated_at = now();
  end if;
  return new;
end;
$$;

create trigger units_vacancy_touch before update on public.units
for each row execute function public.touch_vacancy_updated_at();

create or replace function public.current_role()
returns public.user_role
language sql
stable
security definer
set search_path = public
as $$
  select role from public.profiles where id = auth.uid();
$$;

create or replace function public.is_landlord_of_property(p_property_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.properties
    where id = p_property_id and landlord_id = auth.uid()
  );
$$;

create or replace function public.is_active_caretaker_of_property(p_property_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.property_caretakers
    where property_id = p_property_id
      and caretaker_id = auth.uid()
      and status = 'active'
  );
$$;

create or replace function public.can_manage_property(p_property_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select public.is_landlord_of_property(p_property_id)
      or public.is_active_caretaker_of_property(p_property_id);
$$;

create or replace function public.can_manage_unit(p_unit_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.units u
    where u.id = p_unit_id and public.can_manage_property(u.property_id)
  );
$$;

-- Auto-create profile on signup ---------------------------------------------
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.profiles (id, phone, full_name)
  values (
    new.id,
    coalesce(new.phone, new.raw_user_meta_data->>'phone', ''),
    coalesce(new.raw_user_meta_data->>'full_name', '')
  )
  on conflict (id) do nothing;
  return new;
end;
$$;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- Accept caretaker invite (atomic) ------------------------------------------
create or replace function public.accept_caretaker_invite(invite_code text)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_invite public.caretaker_invites%rowtype;
  v_profile public.profiles%rowtype;
begin
  if auth.uid() is null then
    raise exception 'Not authenticated';
  end if;

  select * into v_profile from public.profiles where id = auth.uid();
  if v_profile.id is null then
    raise exception 'Profile not found';
  end if;

  select * into v_invite
  from public.caretaker_invites
  where code = upper(trim(invite_code))
    and status = 'pending'
    and expires_at > now()
  for update;

  if v_invite.id is null then
    raise exception 'Invite not found or expired';
  end if;

  if v_invite.caretaker_phone is not null
     and v_invite.caretaker_phone <> ''
     and v_profile.phone <> ''
     and v_invite.caretaker_phone <> v_profile.phone then
    raise exception 'Invite phone does not match your account';
  end if;

  if v_profile.role is null then
    update public.profiles set role = 'caretaker' where id = auth.uid();
  elsif v_profile.role = 'seeker' then
    update public.profiles set role = 'caretaker' where id = auth.uid();
  elsif v_profile.role = 'landlord' then
    raise exception 'Landlords cannot accept caretaker invites on the same account';
  end if;

  insert into public.property_caretakers (property_id, caretaker_id, invited_by, status)
  values (v_invite.property_id, auth.uid(), v_invite.invited_by, 'active')
  on conflict (property_id, caretaker_id)
  do update set status = 'active', invited_by = excluded.invited_by;

  update public.caretaker_invites
  set status = 'accepted', accepted_by = auth.uid()
  where id = v_invite.id;

  return v_invite.property_id;
end;
$$;

create or replace function public.create_caretaker_invite(p_property_id uuid, p_phone text default null)
returns public.caretaker_invites
language plpgsql
security definer
set search_path = public
as $$
declare
  v_row public.caretaker_invites;
  v_code text;
begin
  if not public.is_landlord_of_property(p_property_id) then
    raise exception 'Only the landlord can invite caretakers';
  end if;

  v_code := upper(substr(encode(gen_random_bytes(6), 'hex'), 1, 8));

  insert into public.caretaker_invites (code, property_id, invited_by, caretaker_phone)
  values (v_code, p_property_id, auth.uid(), nullif(trim(p_phone), ''))
  returning * into v_row;

  return v_row;
end;
$$;

-- RLS ------------------------------------------------------------------------
alter table public.profiles enable row level security;
alter table public.nairobi_estates enable row level security;
alter table public.properties enable row level security;
alter table public.units enable row level security;
alter table public.unit_media enable row level security;
alter table public.property_caretakers enable row level security;
alter table public.caretaker_invites enable row level security;
alter table public.favorites enable row level security;
alter table public.listing_reports enable row level security;

-- Estates: readable by all authenticated
create policy estates_select on public.nairobi_estates
  for select to authenticated using (true);

-- Profiles
create policy profiles_select_own on public.profiles
  for select to authenticated using (
    id = auth.uid()
    or id in (select landlord_id from public.properties)
    or id in (
      select caretaker_id from public.property_caretakers where status = 'active'
    )
  );

create policy profiles_update_own on public.profiles
  for update to authenticated
  using (id = auth.uid())
  with check (id = auth.uid());

create policy profiles_insert_own on public.profiles
  for insert to authenticated
  with check (id = auth.uid());

-- Properties
create policy properties_select on public.properties
  for select to authenticated using (
    landlord_id = auth.uid()
    or public.is_active_caretaker_of_property(id)
    or exists (
      select 1 from public.units u
      where u.property_id = properties.id
        and u.vacancy_status in ('vacant', 'under_offer')
    )
  );

create policy properties_insert_landlord on public.properties
  for insert to authenticated
  with check (
    landlord_id = auth.uid()
    and public.current_role() = 'landlord'
  );

create policy properties_update_landlord on public.properties
  for update to authenticated
  using (landlord_id = auth.uid())
  with check (landlord_id = auth.uid());

create policy properties_delete_landlord on public.properties
  for delete to authenticated
  using (landlord_id = auth.uid());

-- Units
create policy units_select on public.units
  for select to authenticated using (
    vacancy_status in ('vacant', 'under_offer')
    or public.can_manage_property(property_id)
  );

create policy units_insert on public.units
  for insert to authenticated
  with check (public.can_manage_property(property_id));

create policy units_update on public.units
  for update to authenticated
  using (public.can_manage_property(property_id))
  with check (public.can_manage_property(property_id));

create policy units_delete on public.units
  for delete to authenticated
  using (public.is_landlord_of_property(property_id));

-- Unit media
create policy unit_media_select on public.unit_media
  for select to authenticated using (
    exists (
      select 1 from public.units u
      where u.id = unit_media.unit_id
        and (
          u.vacancy_status in ('vacant', 'under_offer')
          or public.can_manage_property(u.property_id)
        )
    )
  );

create policy unit_media_insert on public.unit_media
  for insert to authenticated
  with check (public.can_manage_unit(unit_id));

create policy unit_media_update on public.unit_media
  for update to authenticated
  using (public.can_manage_unit(unit_id))
  with check (public.can_manage_unit(unit_id));

create policy unit_media_delete on public.unit_media
  for delete to authenticated
  using (public.can_manage_unit(unit_id));

-- Property caretakers
create policy property_caretakers_select on public.property_caretakers
  for select to authenticated using (
    caretaker_id = auth.uid()
    or public.is_landlord_of_property(property_id)
  );

create policy property_caretakers_update_landlord on public.property_caretakers
  for update to authenticated
  using (public.is_landlord_of_property(property_id))
  with check (public.is_landlord_of_property(property_id));

-- Invites: landlord manages; invitee can read pending by code via RPC mostly
create policy caretaker_invites_select on public.caretaker_invites
  for select to authenticated using (
    invited_by = auth.uid()
    or accepted_by = auth.uid()
  );

create policy caretaker_invites_insert on public.caretaker_invites
  for insert to authenticated
  with check (public.is_landlord_of_property(property_id) and invited_by = auth.uid());

create policy caretaker_invites_update on public.caretaker_invites
  for update to authenticated
  using (invited_by = auth.uid())
  with check (invited_by = auth.uid());

-- Favorites
create policy favorites_select on public.favorites
  for select to authenticated using (seeker_id = auth.uid());

create policy favorites_insert on public.favorites
  for insert to authenticated
  with check (seeker_id = auth.uid());

create policy favorites_delete on public.favorites
  for delete to authenticated
  using (seeker_id = auth.uid());

-- Reports
create policy reports_select on public.listing_reports
  for select to authenticated using (reporter_id = auth.uid());

create policy reports_insert on public.listing_reports
  for insert to authenticated
  with check (reporter_id = auth.uid());

-- Storage bucket -------------------------------------------------------------
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'unit-media',
  'unit-media',
  true,
  52428800,
  array['image/jpeg', 'image/png', 'image/webp', 'video/mp4', 'video/quicktime']
)
on conflict (id) do nothing;

create policy unit_media_storage_select on storage.objects
  for select to public
  using (bucket_id = 'unit-media');

create policy unit_media_storage_insert on storage.objects
  for insert to authenticated
  with check (
    bucket_id = 'unit-media'
    and (storage.foldername(name))[1] is not null
    and public.can_manage_unit(((storage.foldername(name))[1])::uuid)
  );

create policy unit_media_storage_update on storage.objects
  for update to authenticated
  using (
    bucket_id = 'unit-media'
    and public.can_manage_unit(((storage.foldername(name))[1])::uuid)
  )
  with check (
    bucket_id = 'unit-media'
    and public.can_manage_unit(((storage.foldername(name))[1])::uuid)
  );

create policy unit_media_storage_delete on storage.objects
  for delete to authenticated
  using (
    bucket_id = 'unit-media'
    and public.can_manage_unit(((storage.foldername(name))[1])::uuid)
  );

grant usage on schema public to authenticated;
grant select on all tables in schema public to authenticated;
grant insert, update, delete on public.profiles to authenticated;
grant insert, update, delete on public.properties to authenticated;
grant insert, update, delete on public.units to authenticated;
grant insert, update, delete on public.unit_media to authenticated;
grant insert, update, delete on public.property_caretakers to authenticated;
grant insert, update, delete on public.caretaker_invites to authenticated;
grant insert, delete on public.favorites to authenticated;
grant insert on public.listing_reports to authenticated;
grant execute on function public.accept_caretaker_invite(text) to authenticated;
grant execute on function public.create_caretaker_invite(uuid, text) to authenticated;
