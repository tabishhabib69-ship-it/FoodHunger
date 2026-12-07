-- 09: receiver position while a pickup is in progress.
create table if not exists public.live_locations (
  request_id uuid primary key references public.pickup_requests(id) on delete cascade,
  lat float8 not null,
  lng float8 not null,
  updated_at timestamptz not null default now()
);
alter table public.live_locations enable row level security;

drop policy if exists live_select on public.live_locations;
create policy live_select on public.live_locations for select to authenticated using (
  exists(select 1 from public.pickup_requests r where r.id = request_id and auth.uid() in (r.donor_id, r.receiver_id)));
drop policy if exists live_insert on public.live_locations;
create policy live_insert on public.live_locations for insert to authenticated with check (
  exists(select 1 from public.pickup_requests r where r.id = request_id and r.receiver_id = auth.uid() and r.status = 'accepted'));
drop policy if exists live_update on public.live_locations;
create policy live_update on public.live_locations for update to authenticated using (
  exists(select 1 from public.pickup_requests r where r.id = request_id and r.receiver_id = auth.uid() and r.status = 'accepted'));
drop policy if exists live_delete on public.live_locations;
create policy live_delete on public.live_locations for delete to authenticated using (
  exists(select 1 from public.pickup_requests r where r.id = request_id and r.receiver_id = auth.uid()));

create or replace function public.clear_live_location() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if new.status <> 'accepted' then delete from public.live_locations where request_id = new.id; end if;
  return new;
end $$;
revoke all on function public.clear_live_location() from public, anon, authenticated;
drop trigger if exists clear_live on public.pickup_requests;
create trigger clear_live after update of status on public.pickup_requests for each row execute function public.clear_live_location();

alter publication supabase_realtime add table public.live_locations;
