-- MedAtlas — Supabase schema
-- Run this in your Supabase project: SQL Editor → New query → paste → Run.
-- It creates the catalog tables (public read), quote + saved-estimate tables,
-- a profiles table linked to auth.users, and Row Level Security policies.

-- ---------- Catalog: procedures ----------
create table if not exists procedures (
  id            text primary key,
  category      text not null,
  name          text not null,
  hospital_days int  not null default 0,
  recovery_days int  not null default 0,
  description   text,
  includes      text[] default '{}',
  home_low_usd  int,                       -- typical home-country cost (US baseline), low
  home_high_usd int,                       -- typical home-country cost (US baseline), high
  sort          int default 100,
  created_at    timestamptz default now()
);

-- ---------- Catalog: hospitals ----------
create table if not exists hospitals (
  id              text primary key,
  code            text not null,           -- 2-letter monogram for the avatar
  name            text not null,
  city            text,
  area            text,
  lat             double precision,
  lng             double precision,
  website         text,
  accreditations  text[] default '{}',     -- e.g. {'NABH','JCI'}  (VERIFY before publishing)
  verified_on     date,                    -- date accreditation was verified; null = not verified yet
  is_active       boolean default true,
  created_at      timestamptz default now()
);

-- ---------- Catalog: which hospital offers which procedure, at what indicative price ----------
create table if not exists hospital_procedures (
  hospital_id   text references hospitals(id) on delete cascade,
  procedure_id  text references procedures(id) on delete cascade,
  package_usd   int not null,              -- INDICATIVE package price; confirm with the hospital
  last_checked  date,
  source        text,
  primary key (hospital_id, procedure_id)
);

-- ---------- User profiles (linked to Supabase Auth) ----------
create table if not exists profiles (
  id          uuid primary key references auth.users(id) on delete cascade,
  full_name   text,
  email       text,
  created_at  timestamptz default now()
);

-- ---------- Quote requests ----------
create table if not exists quotes (
  id             uuid primary key default gen_random_uuid(),
  user_id        uuid references auth.users(id) on delete set null,
  procedure_id   text,
  hospital_id    text,
  country        text,
  name           text,
  email          text,
  phone          text,
  age            int,
  diagnosis      text,
  symptoms       text,
  past_surgeries text,
  medicines      text,
  allergies      text,
  travel_date    date,
  flexibility    text,
  companion      boolean default false,
  notes          text,
  status         text default 'received',  -- received | documents_requested | under_review | quote_sent | closed
  created_at     timestamptz default now()
);

-- ---------- Saved trip estimates ----------
create table if not exists saved_estimates (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid references auth.users(id) on delete cascade,
  payload    jsonb not null,
  created_at timestamptz default now()
);

-- ===================== Row Level Security =====================
alter table procedures          enable row level security;
alter table hospitals           enable row level security;
alter table hospital_procedures enable row level security;
alter table profiles            enable row level security;
alter table quotes              enable row level security;
alter table saved_estimates     enable row level security;

-- Catalog is public (anyone can read; only service role / dashboard can write)
drop policy if exists "catalog read procedures" on procedures;
create policy "catalog read procedures" on procedures for select using (true);
drop policy if exists "catalog read hospitals" on hospitals;
create policy "catalog read hospitals" on hospitals for select using (true);
drop policy if exists "catalog read hp" on hospital_procedures;
create policy "catalog read hp" on hospital_procedures for select using (true);

-- Anyone (including anonymous visitors) may submit a quote request
drop policy if exists "anyone can submit a quote" on quotes;
create policy "anyone can submit a quote" on quotes for insert with check (true);
-- A signed-in user can read only their own quotes
drop policy if exists "owner reads own quotes" on quotes;
create policy "owner reads own quotes" on quotes for select using (auth.uid() = user_id);

-- Profiles: a user can read and edit only their own
drop policy if exists "own profile read" on profiles;
create policy "own profile read" on profiles for select using (auth.uid() = id);
drop policy if exists "own profile upsert" on profiles;
create policy "own profile upsert" on profiles for insert with check (auth.uid() = id);
drop policy if exists "own profile update" on profiles;
create policy "own profile update" on profiles for update using (auth.uid() = id);

-- Saved estimates: owner only
drop policy if exists "own estimates all" on saved_estimates;
create policy "own estimates all" on saved_estimates for all using (auth.uid() = user_id) with check (auth.uid() = user_id);

-- Auto-create a profile row when a user signs up
create or replace function public.handle_new_user()
returns trigger language plpgsql security definer as $$
begin
  insert into public.profiles (id, full_name, email)
  values (new.id, new.raw_user_meta_data->>'full_name', new.email)
  on conflict (id) do nothing;
  return new;
end; $$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();
