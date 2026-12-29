-- StarrIQ v1.3.1 Supabase Schema Migration
-- Tables:
--   1. public.smart_alerts  -> Deduplicated real-time Brawl Stars news & event alerts
--   2. public.user_profiles -> Account recovery & profile sync (Worker-only writes via sb_secret_)
--
-- Security:
--   * Row Level Security (RLS) is ENABLED on every table.
--   * smart_alerts allows public read-only SELECT (for non-sensitive alert feed).
--   * user_profiles denies all public/anon access; sensitive reads & upserts go
--     strictly through the Cloudflare Worker using SUPABASE_SECRET_KEY in `apikey`.

create extension if not exists pgcrypto;

-- ---------------------------------------------------------------------------
-- Helper trigger function for automatic updated_at maintenance
-- ---------------------------------------------------------------------------
create or replace function public.set_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = timezone('utc', now());
  return new;
end;
$$;

-- ---------------------------------------------------------------------------
-- 1. public.smart_alerts
-- ---------------------------------------------------------------------------
create table if not exists public.smart_alerts (
  id uuid primary key default gen_random_uuid(),
  source_hash text not null unique,
  external_id text not null unique,
  category text not null check (category in ('official', 'balance', 'early_access', 'rumor', 'event')),
  title text not null,
  title_fa text not null,
  summary text not null default '',
  summary_fa text not null default '',
  source_name text not null,
  url text not null,
  image_url text,
  published_at timestamptz not null default timezone('utc', now()),
  notified_at timestamptz,
  onesignal_notification_id text,
  created_at timestamptz not null default timezone('utc', now())
);

create index if not exists idx_smart_alerts_published_at
  on public.smart_alerts (published_at desc);

create index if not exists idx_smart_alerts_category_published
  on public.smart_alerts (category, published_at desc);

alter table public.smart_alerts enable row level security;

drop policy if exists "smart_alerts_public_read" on public.smart_alerts;
create policy "smart_alerts_public_read"
  on public.smart_alerts
  for select
  to anon, authenticated
  using (true);

-- Explicitly no insert/update/delete policies for anon/authenticated.
-- Only the Cloudflare Worker (sb_secret_) performs writes.

-- ---------------------------------------------------------------------------
-- 2. public.user_profiles
-- ---------------------------------------------------------------------------
create table if not exists public.user_profiles (
  player_tag text primary key check (player_tag ~ '^[0289PYLQGRJCUV]{3,12}$'),
  player_name text not null,
  icon_id integer not null default 28000000,
  avatar_url text not null default '',
  trophies integer not null default 0 check (trophies >= 0),
  highest_trophies integer not null default 0 check (highest_trophies >= 0),
  club_name text,
  club_tag text,
  power11_count integer not null default 0 check (power11_count >= 0),
  owned_brawlers integer not null default 0 check (owned_brawlers >= 0),
  recovery_token_hash text,
  device_id text,
  locale text not null default 'fa' check (locale in ('fa', 'en')),
  notifications_enabled boolean not null default true,
  created_at timestamptz not null default timezone('utc', now()),
  updated_at timestamptz not null default timezone('utc', now())
);

create index if not exists idx_user_profiles_updated_at
  on public.user_profiles (updated_at desc);

drop trigger if exists trg_user_profiles_updated_at on public.user_profiles;
create trigger trg_user_profiles_updated_at
  before update on public.user_profiles
  for each row
  execute function public.set_updated_at();

alter table public.user_profiles enable row level security;

-- Strictly zero public policies on user_profiles so tags/profiles cannot be
-- enumerated or overwritten with the publishable key.
-- Account recovery lookup & upsert are mediated by the Cloudflare Worker.
