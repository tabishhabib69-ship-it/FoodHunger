-- Copy of the migration already applied on the live project. Do not edit.
create extension if not exists pgcrypto;

create table if not exists public.user_profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text not null default '',
  email text, phone text, address text,
  role text not null default 'receiver' check (role in ('donor','receiver','admin')),
  user_type text default 'Individual',
  avatar_url text,
  is_blocked boolean not null default false,
  is_verified boolean not null default false,
  lat double precision, lng double precision, spot_address text,
  created_at timestamptz not null default now()
);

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

create index if not exists food_posts_donor_idx on public.food_posts(donor_id);
create index if not exists food_posts_status_idx on public.food_posts(status);
create index if not exists pickup_requests_donor_idx on public.pickup_requests(donor_id);
create index if not exists pickup_requests_receiver_idx on public.pickup_requests(receiver_id);;
