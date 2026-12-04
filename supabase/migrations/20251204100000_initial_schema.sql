-- Campus Connect — initial schema (Phase 1)
-- Run via Supabase SQL Editor or: supabase db push
-- Requires Auth email confirmation enabled in the Supabase dashboard.

-- ---------------------------------------------------------------------------
-- Extensions
-- ---------------------------------------------------------------------------
create extension if not exists "pgcrypto";

-- ---------------------------------------------------------------------------
-- Colleges (multi-college ready; CCET seeded first)
-- ---------------------------------------------------------------------------
create table if not exists public.colleges (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  slug text not null unique,
  email_domain text not null unique,
  is_active boolean not null default true,
  created_at timestamptz not null default now()
);

insert into public.colleges (name, slug, email_domain)
values (
  'Chandigarh College of Engineering and Technology',
  'ccet',
  'ccet.ac.in'
)
on conflict (email_domain) do nothing;

-- ---------------------------------------------------------------------------
-- Profiles (1:1 with auth.users)
-- ---------------------------------------------------------------------------
create table if not exists public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  college_id uuid not null references public.colleges (id),
  full_name text not null default '',
  department text,
  academic_year text,
  avatar_url text,
  bio text,
  interests text[] not null default '{}',
  skills text[] not null default '{}',
  social_links jsonb not null default '{}'::jsonb,
  is_discoverable boolean not null default true,
  profile_completed boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint profiles_full_name_length check (char_length(full_name) <= 120),
  constraint profiles_bio_length check (bio is null or char_length(bio) <= 500)
);

create index if not exists profiles_college_id_idx on public.profiles (college_id);
create index if not exists profiles_discoverable_idx
  on public.profiles (college_id)
  where is_discoverable = true and profile_completed = true;

-- ---------------------------------------------------------------------------
-- updated_at trigger
-- ---------------------------------------------------------------------------
create or replace function public.set_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

drop trigger if exists profiles_set_updated_at on public.profiles;
create trigger profiles_set_updated_at
before update on public.profiles
for each row execute function public.set_updated_at();

-- ---------------------------------------------------------------------------
-- Resolve college from auth user email domain
-- ---------------------------------------------------------------------------
create or replace function public.college_id_for_email(user_email text)
returns uuid
language sql
stable
security definer
set search_path = public
as $$
  select c.id
  from public.colleges c
  where c.is_active = true
    and lower(split_part(user_email, '@', 2)) = lower(c.email_domain)
  limit 1;
$$;

-- ---------------------------------------------------------------------------
-- Auto-create a profile row when a user signs up
-- ---------------------------------------------------------------------------
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  resolved_college_id uuid;
  meta_name text;
begin
  resolved_college_id := public.college_id_for_email(new.email);

  if resolved_college_id is null then
    raise exception 'Email domain is not associated with an active college';
  end if;

  meta_name := coalesce(
    nullif(trim(new.raw_user_meta_data ->> 'full_name'), ''),
    split_part(new.email, '@', 1)
  );

  insert into public.profiles (id, college_id, full_name)
  values (new.id, resolved_college_id, meta_name);

  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
after insert on auth.users
for each row execute function public.handle_new_user();

-- ---------------------------------------------------------------------------
-- Helper: current user's college
-- ---------------------------------------------------------------------------
create or replace function public.current_user_college_id()
returns uuid
language sql
stable
security definer
set search_path = public
as $$
  select p.college_id from public.profiles p where p.id = auth.uid();
$$;

-- ---------------------------------------------------------------------------
-- Row Level Security
-- ---------------------------------------------------------------------------
alter table public.colleges enable row level security;
alter table public.profiles enable row level security;

-- Colleges: authenticated users can read active colleges
drop policy if exists "colleges_select_active" on public.colleges;
create policy "colleges_select_active"
on public.colleges
for select
to authenticated
using (is_active = true);

-- Profiles: read own profile always
drop policy if exists "profiles_select_own" on public.profiles;
create policy "profiles_select_own"
on public.profiles
for select
to authenticated
using (id = auth.uid());

-- Profiles: read discoverable completed peers in same college (Phase 3 Discover)
drop policy if exists "profiles_select_same_college_discoverable" on public.profiles;
create policy "profiles_select_same_college_discoverable"
on public.profiles
for select
to authenticated
using (
  profile_completed = true
  and is_discoverable = true
  and college_id = public.current_user_college_id()
);

-- Profiles: update own row only
drop policy if exists "profiles_update_own" on public.profiles;
create policy "profiles_update_own"
on public.profiles
for update
to authenticated
using (id = auth.uid())
with check (
  id = auth.uid()
  and college_id = public.current_user_college_id()
);

-- No direct client inserts — created by trigger only
-- No deletes from client — cascade from auth.users

-- ---------------------------------------------------------------------------
-- Storage bucket for avatars (optional uploads)
-- ---------------------------------------------------------------------------
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'avatars',
  'avatars',
  true,
  2097152,
  array['image/jpeg', 'image/png', 'image/webp', 'image/gif']
)
on conflict (id) do nothing;

drop policy if exists "avatars_public_read" on storage.objects;
create policy "avatars_public_read"
on storage.objects
for select
to public
using (bucket_id = 'avatars');

drop policy if exists "avatars_insert_own" on storage.objects;
create policy "avatars_insert_own"
on storage.objects
for insert
to authenticated
with check (
  bucket_id = 'avatars'
  and (storage.foldername(name))[1] = auth.uid()::text
);

drop policy if exists "avatars_update_own" on storage.objects;
create policy "avatars_update_own"
on storage.objects
for update
to authenticated
using (
  bucket_id = 'avatars'
  and (storage.foldername(name))[1] = auth.uid()::text
)
with check (
  bucket_id = 'avatars'
  and (storage.foldername(name))[1] = auth.uid()::text
);

drop policy if exists "avatars_delete_own" on storage.objects;
create policy "avatars_delete_own"
on storage.objects
for delete
to authenticated
using (
  bucket_id = 'avatars'
  and (storage.foldername(name))[1] = auth.uid()::text
);
