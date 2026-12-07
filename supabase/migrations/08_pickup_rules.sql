-- 08: 10 km rule and all request state changes as database functions.

create or replace function public.distance_km(lat1 float8, lng1 float8, lat2 float8, lng2 float8) returns float8
language sql immutable as $$
  select 2 * 6371 * asin(least(1, sqrt(
    power(sin(radians(lat2 - lat1) / 2), 2) +
    cos(radians(lat1)) * cos(radians(lat2)) * power(sin(radians(lng2 - lng1) / 2), 2))))
$$;

create or replace function public.real_point(lat float8, lng float8) returns boolean
language sql immutable as $$
  select lat is not null and lng is not null and not (abs(lat - 33.7715) < 0.00001 and abs(lng - 72.7511) < 0.00001)
$$;

alter table public.pickup_requests add column if not exists decline_reason text;
alter table public.pickup_requests add column if not exists cancel_reason text;
alter table public.pickup_requests add column if not exists distance_km float8;

-- Saved Hungerspot first, otherwise the GPS point sent by the app.
create or replace function public.pickup_distance_km(p_food uuid, p_lat float8 default null, p_lng float8 default null)
returns float8 language sql stable security definer set search_path = public as $$
  select case when public.real_point(o.lat, o.lng) and public.real_point(f.donor_lat, f.donor_lng)
              then public.distance_km(o.lat, o.lng, f.donor_lat, f.donor_lng) end
    from public.food_posts f,
         (select case when public.real_point(u.lat, u.lng) then u.lat else p_lat end as lat,
                 case when public.real_point(u.lat, u.lng) then u.lng else p_lng end as lng
            from public.user_profiles u where u.id = auth.uid()) o
   where f.id = p_food
$$;

create or replace function public.create_request(p_food uuid, p_lat float8 default null, p_lng float8 default null)
returns uuid language plpgsql security definer set search_path = public as $$
declare me public.user_profiles; f public.food_posts; d float8; rid uuid;
begin
  select * into me from public.user_profiles where id = auth.uid();
  if me.id is null or me.is_blocked then raise exception 'NOT_ALLOWED'; end if;
  if me.role <> 'receiver' then raise exception 'ONLY_RECEIVERS'; end if;
  -- The row lock plus the status test means only one receiver can claim a donation.
  select * into f from public.food_posts where id = p_food for update;
  if f.id is null or f.status <> 'pending' or f.expiry_time <= now() then raise exception 'FOOD_UNAVAILABLE'; end if;
  d := public.pickup_distance_km(p_food, p_lat, p_lng);
  if d is null then raise exception 'LOCATION_REQUIRED'; end if;
  if d > 10 then raise exception 'OUT_OF_RANGE'; end if;

  update public.food_posts set status = 'in_progress', receiver_id = me.id, receiver_name = me.full_name where id = f.id;
  insert into public.pickup_requests(food_id, donor_id, receiver_id, meal_name, receiver_name, receiver_address, expires_at, distance_km)
  values (f.id, f.donor_id, me.id, f.meal_name, me.full_name, coalesce(nullif(me.spot_address, ''), me.address), now() + interval '120 seconds', d)
  returning id into rid;
  perform public.notify_user(f.donor_id, 'New food request', me.full_name || ' requested ' || f.meal_name, 'request', 'request', rid);
  return rid;
end $$;

-- Clients can no longer write requests directly. The policy stays as a second line of defence.
drop policy if exists req_insert on public.pickup_requests;
create policy req_insert on public.pickup_requests for insert to authenticated
  with check (receiver_id = auth.uid() and coalesce(public.pickup_distance_km(food_id) <= 10, false));
drop policy if exists req_update on public.pickup_requests;
revoke insert, update, delete on public.pickup_requests from anon, authenticated;

create or replace function public.respond_request(p_request uuid, p_accept boolean, p_reason text default null)
returns void language plpgsql security definer set search_path = public as $$
declare r public.pickup_requests;
begin
  select * into r from public.pickup_requests where id = p_request for update;
  if r.id is null or r.donor_id <> auth.uid() then raise exception 'NOT_ALLOWED'; end if;
  if r.status <> 'pending' or r.expires_at <= now() then raise exception 'REQUEST_CLOSED'; end if;
  if p_accept then
    update public.pickup_requests set status = 'accepted' where id = r.id;
    update public.food_posts set status = 'accepted' where id = r.food_id;
    perform public.notify_user(r.receiver_id, 'Request accepted', 'Your request for ' || r.meal_name || ' has been accepted!', 'accepted', 'request', r.id);
  else
    update public.pickup_requests set status = 'rejected', decline_reason = nullif(trim(p_reason), '') where id = r.id;
    update public.food_posts set status = 'pending', receiver_id = null, receiver_name = null where id = r.food_id;
    perform public.notify_user(r.receiver_id, 'Request declined',
      'Your request for ' || r.meal_name || ' was declined.' || coalesce(' ' || nullif(trim(p_reason), ''), ''), 'info', 'request', r.id);
  end if;
end $$;

create or replace function public.cancel_request(p_request uuid) returns void
language plpgsql security definer set search_path = public as $$
declare r public.pickup_requests;
begin
  select * into r from public.pickup_requests where id = p_request for update;
  if r.id is null or auth.uid() not in (r.donor_id, r.receiver_id) then raise exception 'NOT_ALLOWED'; end if;
  if r.status not in ('pending', 'accepted') then return; end if;
  update public.pickup_requests set status = 'cancelled' where id = r.id;
  update public.food_posts set status = 'pending', receiver_id = null, receiver_name = null where id = r.food_id;
  perform public.notify_user(case when auth.uid() = r.donor_id then r.receiver_id else r.donor_id end,
    'Request cancelled', 'The request for ' || r.meal_name || ' was cancelled.', 'info', 'request', r.id);
end $$;

create or replace function public.expire_request(p_request uuid) returns void
language plpgsql security definer set search_path = public as $$
declare r public.pickup_requests;
begin
  select * into r from public.pickup_requests where id = p_request for update;
  if r.id is null or auth.uid() not in (r.donor_id, r.receiver_id) then raise exception 'NOT_ALLOWED'; end if;
  if r.status <> 'pending' or r.expires_at > now() then return; end if;
  update public.pickup_requests set status = 'expired' where id = r.id;
  update public.food_posts set status = 'pending', receiver_id = null, receiver_name = null where id = r.food_id and status = 'in_progress';
  perform public.notify_user(r.receiver_id, 'Request timed out', 'The donor did not answer your request for ' || r.meal_name || '.', 'info', 'request', r.id);
end $$;

-- Same job name and schedule as migration 05; now also tells the receiver.
create or replace function public.expire_stale_requests() returns void
language plpgsql security definer set search_path = public as $$
declare r record;
begin
  for r in update public.pickup_requests set status = 'expired'
            where status = 'pending' and expires_at < now()
        returning id, food_id, receiver_id, meal_name loop
    update public.food_posts set status = 'pending', receiver_id = null, receiver_name = null
     where id = r.food_id and status = 'in_progress';
    perform public.notify_user(r.receiver_id, 'Request timed out', 'The donor did not answer your request for ' || r.meal_name || '.', 'info', 'request', r.id);
  end loop;
end $$;

create or replace function public.confirm_receiver_spot(p_request uuid, p_lat float8, p_lng float8, p_address text)
returns void language plpgsql security definer set search_path = public as $$
begin
  if not public.real_point(p_lat, p_lng) then raise exception 'LOCATION_REQUIRED'; end if;
  update public.pickup_requests set receiver_lat = p_lat, receiver_lng = p_lng, receiver_address = p_address, receiver_confirmed = true
   where id = p_request and receiver_id = auth.uid() and status = 'accepted';
  if not found then raise exception 'REQUEST_CLOSED'; end if;
end $$;

create or replace function public.mark_received(p_request uuid) returns void
language plpgsql security definer set search_path = public as $$
declare r public.pickup_requests;
begin
  select * into r from public.pickup_requests where id = p_request for update;
  if r.id is null or r.receiver_id <> auth.uid() then raise exception 'NOT_ALLOWED'; end if;
  if r.status <> 'accepted' then raise exception 'REQUEST_CLOSED'; end if;
  update public.pickup_requests set status = 'completed', received_at = now() where id = r.id;
  update public.food_posts set status = 'received' where id = r.food_id;
  perform public.notify_user(r.donor_id, 'Food received', r.receiver_name || ' received ' || r.meal_name || '. Thank you!', 'received', 'request', r.id);
end $$;

create or replace function public.cancel_donation(p_food uuid, p_reason text default null) returns void
language plpgsql security definer set search_path = public as $$
declare f public.food_posts; r public.pickup_requests;
begin
  select * into f from public.food_posts where id = p_food for update;
  if f.id is null or f.donor_id <> auth.uid() then raise exception 'NOT_ALLOWED'; end if;
  if f.status not in ('pending', 'in_progress', 'accepted') then raise exception 'DONATION_CLOSED'; end if;
  if f.status = 'accepted' and nullif(trim(p_reason), '') is null then raise exception 'REASON_REQUIRED'; end if;
  for r in select * from public.pickup_requests where food_id = f.id and status in ('pending', 'accepted') loop
    update public.pickup_requests set status = 'cancelled', cancel_reason = nullif(trim(p_reason), '') where id = r.id;
    perform public.notify_user(r.receiver_id, 'Donation cancelled',
      'The donor cancelled ' || f.meal_name || '.' || coalesce(' ' || nullif(trim(p_reason), ''), ''), 'info', 'request', r.id);
  end loop;
  update public.food_posts set status = 'cancelled', receiver_id = null, receiver_name = null where id = f.id;
end $$;

-- Only the donor (or an admin) edits a donation, and only while it is pending.
drop policy if exists food_update on public.food_posts;
create policy food_update on public.food_posts for update to authenticated
  using (donor_id = auth.uid() or public.is_admin()) with check (donor_id = auth.uid() or public.is_admin());
drop policy if exists food_delete on public.food_posts;
create policy food_delete on public.food_posts for delete to authenticated
  using ((donor_id = auth.uid() and status in ('pending', 'cancelled')) or public.is_admin());
drop policy if exists food_insert on public.food_posts;
create policy food_insert on public.food_posts for insert to authenticated
  with check (donor_id = auth.uid() and status = 'pending' and receiver_id is null);

-- Direct client writes run as "authenticated"; the functions above run as their owner.
create or replace function public.protect_food_state() returns trigger
language plpgsql set search_path = public as $$
begin
  if current_user = 'authenticated' and not public.is_admin() then
    if new.status is distinct from old.status or new.receiver_id is distinct from old.receiver_id
       or new.donor_id is distinct from old.donor_id then raise exception 'NOT_ALLOWED'; end if;
    if old.status <> 'pending' then raise exception 'DONATION_CLOSED'; end if;
  end if;
  return new;
end $$;
drop trigger if exists protect_food on public.food_posts;
create trigger protect_food before update on public.food_posts for each row execute function public.protect_food_state();

-- Phone numbers are handed out only to the two people of an accepted request.
create or replace function public.request_contact(p_request uuid)
returns table(user_id uuid, full_name text, phone text, avatar_url text, rating float8, rating_count int)
language sql stable security definer set search_path = public as $$
  select u.id, u.full_name,
         case when r.status in ('accepted', 'completed') then u.phone end,
         u.avatar_url,
         (select avg(rating)::float8 from public.feedback f where f.to_user = u.id),
         (select count(*)::int from public.feedback f where f.to_user = u.id)
    from public.pickup_requests r
    join public.user_profiles u on u.id = case when r.donor_id = auth.uid() then r.receiver_id else r.donor_id end
   where r.id = p_request and auth.uid() in (r.donor_id, r.receiver_id)
$$;

drop policy if exists fb_insert on public.feedback;
create policy fb_insert on public.feedback for insert to authenticated with check (
  from_user = auth.uid() and rating between 1 and 5 and exists(
    select 1 from public.pickup_requests r where r.id = request_id and r.status = 'completed'
       and ((r.donor_id = auth.uid() and r.receiver_id = to_user) or (r.receiver_id = auth.uid() and r.donor_id = to_user))));

do $$
declare fn text;
begin
  foreach fn in array array['pickup_distance_km(uuid,float8,float8)', 'create_request(uuid,float8,float8)',
    'respond_request(uuid,boolean,text)', 'cancel_request(uuid)', 'expire_request(uuid)',
    'confirm_receiver_spot(uuid,float8,float8,text)', 'mark_received(uuid)', 'cancel_donation(uuid,text)', 'request_contact(uuid)'] loop
    execute format('revoke all on function public.%s from public, anon', fn);
    execute format('grant execute on function public.%s to authenticated', fn);
  end loop;
end $$;
revoke all on function public.expire_stale_requests() from public, anon, authenticated;
revoke all on function public.protect_food_state() from public, anon, authenticated;
