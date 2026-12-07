-- =====================================================================
-- RESERVE (Smart Food Waste & Donation App) - Supabase schema
-- Run this whole file in: Supabase Dashboard -> SQL Editor
-- =====================================================================

create extension if not exists pgcrypto;

-- ---------- profiles ------------------------------------------------
create table if not exists public.user_profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text not null default '',
  email text,
  phone text,
  address text,
  role text not null default 'receiver' check (role in ('donor','receiver','admin')),
  user_type text default 'Individual',
  avatar_url text,
  is_blocked boolean not null default false,
  is_verified boolean not null default false,
  lat double precision,
  lng double precision,
  spot_address text,
  created_at timestamptz not null default now()
);

-- create profile automatically on sign up (role can never be 'admin' from the app)
create or replace function public.handle_new_user() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  insert into public.user_profiles(id, full_name, email, phone, address, role, user_type)
  values (
    new.id,
    coalesce(new.raw_user_meta_data->>'full_name',''),
    new.email,
    new.raw_user_meta_data->>'phone',
    new.raw_user_meta_data->>'address',
    case when new.raw_user_meta_data->>'role' in ('donor','receiver')
         then new.raw_user_meta_data->>'role' else 'receiver' end,
    coalesce(new.raw_user_meta_data->>'user_type','Individual')
  );
  return new;
end $$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created after insert on auth.users
  for each row execute function public.handle_new_user();

create or replace function public.is_admin() returns boolean
language sql stable security definer set search_path = public as $$
  select exists(select 1 from public.user_profiles where id = auth.uid() and role = 'admin')
$$;

-- only admins may change role / is_blocked / is_verified
create or replace function public.protect_profile_fields() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if not public.is_admin() and auth.uid() is not null then
    new.role := old.role;
    new.is_blocked := old.is_blocked;
    new.is_verified := old.is_verified;
  end if;
  return new;
end $$;
drop trigger if exists protect_profile on public.user_profiles;
create trigger protect_profile before update on public.user_profiles
  for each row execute function public.protect_profile_fields();

-- ---------- food & requests ----------------------------------------
create table if not exists public.food_posts (
  id uuid primary key default gen_random_uuid(),
  donor_id uuid not null references public.user_profiles(id) on delete cascade,
  donor_name text,
  meal_name text not null,
  meal_type text,
  category text default 'Veg',
  quantity int not null default 1,
  cooked_time timestamptz not null,
  expiry_time timestamptz not null,
  image_url text,
  -- pending | in_progress | accepted | received   ('expired' is computed in the app)
  status text not null default 'pending',
  receiver_id uuid references public.user_profiles(id) on delete set null,
  receiver_name text,
  donor_lat double precision,
  donor_lng double precision,
  donor_address text,
  created_at timestamptz not null default now()
);

create table if not exists public.pickup_requests (
  id uuid primary key default gen_random_uuid(),
  food_id uuid not null references public.food_posts(id) on delete cascade,
  donor_id uuid not null references public.user_profiles(id) on delete cascade,
  receiver_id uuid not null references public.user_profiles(id) on delete cascade,
  meal_name text,
  receiver_name text,
  receiver_address text,
  pickup_method text not null default 'self',
  -- pending | accepted | rejected | expired | cancelled | completed
  status text not null default 'pending',
  expires_at timestamptz not null,
  receiver_lat double precision,
  receiver_lng double precision,
  receiver_confirmed boolean not null default false,
  received_at timestamptz,
  created_at timestamptz not null default now()
);

create table if not exists public.hunger_spots (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.user_profiles(id) on delete cascade,
  lat double precision not null,
  lng double precision not null,
  address text,
  created_at timestamptz not null default now()
);

create table if not exists public.feedback (
  id uuid primary key default gen_random_uuid(),
  request_id uuid references public.pickup_requests(id) on delete set null,
  food_id uuid references public.food_posts(id) on delete set null,
  from_user uuid references public.user_profiles(id) on delete set null,
  to_user uuid references public.user_profiles(id) on delete set null,
  from_role text,
  name text,
  rating int not null default 5,
  message text,
  created_at timestamptz not null default now()
);

-- ---------- community ----------------------------------------------
create table if not exists public.groups (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  description text,
  is_public boolean not null default true,
  creator_id uuid references public.user_profiles(id) on delete set null,
  created_at timestamptz not null default now()
);

create table if not exists public.group_members (
  id uuid primary key default gen_random_uuid(),
  group_id uuid not null references public.groups(id) on delete cascade,
  user_id uuid not null references public.user_profiles(id) on delete cascade,
  role text not null default 'member',
  created_at timestamptz not null default now(),
  unique (group_id, user_id)
);

create table if not exists public.group_messages (
  id uuid primary key default gen_random_uuid(),
  group_id uuid not null references public.groups(id) on delete cascade,
  sender_id uuid references public.user_profiles(id) on delete set null,
  sender_name text,
  content text not null,
  created_at timestamptz not null default now()
);

create table if not exists public.events (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  description text,
  event_date timestamptz not null,
  location text,
  organizer_name text,
  image_url text,
  creator_id uuid references public.user_profiles(id) on delete set null,
  created_at timestamptz not null default now()
);

create table if not exists public.event_registrations (
  id uuid primary key default gen_random_uuid(),
  event_id uuid not null references public.events(id) on delete cascade,
  user_id uuid not null references public.user_profiles(id) on delete cascade,
  full_name text,
  phone text,
  email text,
  created_at timestamptz not null default now(),
  unique (event_id, user_id)
);

create table if not exists public.community_posts (
  id uuid primary key default gen_random_uuid(),
  author_id uuid references public.user_profiles(id) on delete set null,
  author_name text,
  content text not null,
  image_url text,
  created_at timestamptz not null default now()
);

create table if not exists public.post_likes (
  id uuid primary key default gen_random_uuid(),
  post_id uuid not null references public.community_posts(id) on delete cascade,
  user_id uuid not null references public.user_profiles(id) on delete cascade,
  unique (post_id, user_id)
);

create table if not exists public.post_comments (
  id uuid primary key default gen_random_uuid(),
  post_id uuid not null references public.community_posts(id) on delete cascade,
  user_id uuid references public.user_profiles(id) on delete set null,
  user_name text,
  content text not null,
  created_at timestamptz not null default now()
);

create table if not exists public.awareness_posts (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  content text not null,
  -- Tip | Fact | Campaign | Success Story
  category text not null default 'Tip',
  -- All | Donors | Receivers
  audience text not null default 'All',
  image_url text,
  created_at timestamptz not null default now()
);

-- ---------- moderation & notifications -----------------------------
create table if not exists public.reports (
  id uuid primary key default gen_random_uuid(),
  reporter_id uuid references public.user_profiles(id) on delete set null,
  target_type text not null,   -- post | group | event
  target_id uuid not null,
  owner_id uuid,
  target_title text,
  reason text,
  status text not null default 'open',  -- open | removed | dismissed
  created_at timestamptz not null default now()
);

create table if not exists public.notifications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.user_profiles(id) on delete cascade,
  title text not null,
  body text,
  type text not null default 'info',   -- info | request | accepted | received | removal
  is_read boolean not null default false,
  created_at timestamptz not null default now()
);

-- =====================================================================
-- Row Level Security
-- NOTE: these policies are intentionally simple (any signed-in user can
-- read/write). Tighten them before going to production.
-- =====================================================================
alter table public.user_profiles enable row level security;
create policy "profiles read" on public.user_profiles for select to authenticated using (true);
create policy "profiles update own or admin" on public.user_profiles for update to authenticated
  using (id = auth.uid() or public.is_admin());

do $$
declare t text;
begin
  foreach t in array array[
    'food_posts','pickup_requests','hunger_spots','feedback','groups','group_members',
    'group_messages','events','event_registrations','community_posts','post_likes',
    'post_comments','awareness_posts','reports'
  ] loop
    execute format('alter table public.%I enable row level security', t);
    execute format('create policy "%s read" on public.%I for select to authenticated using (true)', t, t);
    execute format('create policy "%s insert" on public.%I for insert to authenticated with check (true)', t, t);
    execute format('create policy "%s update" on public.%I for update to authenticated using (true)', t, t);
    execute format('create policy "%s delete" on public.%I for delete to authenticated using (true)', t, t);
  end loop;
end $$;

alter table public.notifications enable row level security;
create policy "notif read own or admin" on public.notifications for select to authenticated
  using (user_id = auth.uid() or public.is_admin());
create policy "notif insert" on public.notifications for insert to authenticated with check (true);
create policy "notif update own" on public.notifications for update to authenticated
  using (user_id = auth.uid());

-- =====================================================================
-- Realtime
-- =====================================================================
alter publication supabase_realtime add table
  public.food_posts, public.pickup_requests, public.groups, public.group_members,
  public.group_messages, public.events, public.event_registrations,
  public.awareness_posts, public.notifications;

-- =====================================================================
-- Storage bucket for images (food photos, event / post / awareness images)
-- =====================================================================
insert into storage.buckets (id, name, public) values ('images', 'images', true)
  on conflict (id) do nothing;
create policy "images public read" on storage.objects for select using (bucket_id = 'images');
create policy "images upload" on storage.objects for insert to authenticated with check (bucket_id = 'images');

-- =====================================================================
-- Make yourself an admin (after signing up once in the app):
--   update public.user_profiles set role = 'admin' where email = 'you@example.com';
-- =====================================================================
