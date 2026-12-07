-- 12: event venue, capacity, cancellation; only donors organise.
alter table public.events add column if not exists lat float8;
alter table public.events add column if not exists lng float8;
alter table public.events add column if not exists capacity int check (capacity > 0);
alter table public.events add column if not exists registered_count int not null default 0;
alter table public.events add column if not exists cancelled boolean not null default false;
update public.events e set registered_count = (select count(*) from public.event_registrations r where r.event_id = e.id);

drop policy if exists ev_insert on public.events;
create policy ev_insert on public.events for insert to authenticated with check (
  creator_id = auth.uid() and exists(select 1 from public.user_profiles u where u.id = auth.uid() and u.role in ('donor', 'admin')));

create or replace function public.event_registration_guard() returns trigger
language plpgsql security definer set search_path = public as $$
declare e public.events;
begin
  if tg_op = 'INSERT' then
    select * into e from public.events where id = new.event_id for update;
    if e.cancelled or e.event_date <= now() then raise exception 'EVENT_CLOSED'; end if;
    if e.capacity is not null and e.registered_count >= e.capacity then raise exception 'EVENT_FULL'; end if;
    update public.events set registered_count = registered_count + 1 where id = e.id;
    return new;
  end if;
  update public.events set registered_count = greatest(registered_count - 1, 0) where id = old.event_id;
  return old;
end $$;
drop trigger if exists event_registration_count on public.event_registrations;
create trigger event_registration_count before insert or delete on public.event_registrations
  for each row execute function public.event_registration_guard();

-- Registered people are told when an upcoming event is cancelled or deleted.
create or replace function public.event_notify_cancel() returns trigger
language plpgsql security definer set search_path = public as $$
declare r record;
begin
  if tg_op = 'DELETE' then
    if not old.cancelled and old.event_date > now() then
      for r in select user_id from public.event_registrations where event_id = old.id loop
        perform public.notify_user(r.user_id, 'Event cancelled', old.title, 'info');
      end loop;
    end if;
    return old;
  end if;
  if new.cancelled and not old.cancelled then
    for r in select user_id from public.event_registrations where event_id = old.id loop
      perform public.notify_user(r.user_id, 'Event cancelled', old.title, 'info', 'event', old.id);
    end loop;
  end if;
  return new;
end $$;
drop trigger if exists event_cancelled on public.events;
create trigger event_cancelled before update or delete on public.events for each row execute function public.event_notify_cancel();

revoke all on function public.event_registration_guard() from public, anon, authenticated;
revoke all on function public.event_notify_cancel() from public, anon, authenticated;
