-- 07: notification links, profile privacy, report notes, comment editing, food validation.
-- Apply together with the matching app version: the app now reads profiles through RPCs.

alter table public.notifications add column if not exists ref_type text;
alter table public.notifications add column if not exists ref_id uuid;

create or replace function public.notify_user(p_user uuid, p_title text, p_body text, p_type text,
  p_ref_type text default null, p_ref_id uuid default null) returns void
language sql security definer set search_path = public as $$
  insert into public.notifications(user_id, title, body, type, ref_type, ref_id)
  values (p_user, p_title, p_body, p_type, p_ref_type, p_ref_id)
$$;
revoke all on function public.notify_user(uuid,text,text,text,text,uuid) from public, anon, authenticated;

-- Notifications are now created by database functions; only admins insert directly.
drop policy if exists notif_insert on public.notifications;
create policy notif_insert on public.notifications for insert to authenticated with check (public.is_admin());

-- Phone, email, address and coordinates are no longer readable by other users.
revoke select on public.user_profiles from anon, authenticated;
grant select (id, full_name, role, user_type, avatar_url, is_blocked, is_verified, created_at)
  on public.user_profiles to authenticated;

create or replace function public.my_profile() returns setof public.user_profiles
language sql stable security definer set search_path = public as $$
  select * from public.user_profiles where id = auth.uid()
$$;
create or replace function public.admin_profiles() returns setof public.user_profiles
language sql stable security definer set search_path = public as $$
  select * from public.user_profiles where public.is_admin() and role <> 'admin' order by created_at desc
$$;
revoke all on function public.my_profile() from public, anon;
revoke all on function public.admin_profiles() from public, anon;
grant execute on function public.my_profile() to authenticated;
grant execute on function public.admin_profiles() to authenticated;

alter table public.reports add column if not exists note text;

drop policy if exists comments_update on public.post_comments;
create policy comments_update on public.post_comments for update to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());
drop policy if exists posts_update on public.community_posts;
create policy posts_update on public.community_posts for update to authenticated
  using (author_id = auth.uid()) with check (author_id = auth.uid());

-- A donation needs a real pickup point and sensible times. Old rows are not re-checked.
create or replace function public.validate_food_post() returns trigger
language plpgsql set search_path = public as $$
begin
  if tg_op = 'INSERT' or new.donor_lat is distinct from old.donor_lat or new.donor_lng is distinct from old.donor_lng then
    if new.donor_lat is null or new.donor_lng is null
       or (abs(new.donor_lat - 33.7715) < 0.00001 and abs(new.donor_lng - 72.7511) < 0.00001) then
      raise exception 'PICKUP_LOCATION_REQUIRED';
    end if;
  end if;
  if tg_op = 'INSERT' or new.cooked_time is distinct from old.cooked_time then
    if new.cooked_time > now() + interval '5 minutes' then raise exception 'COOKED_IN_FUTURE'; end if;
    if new.cooked_time < now() - interval '25 hours' then raise exception 'COOKED_TOO_OLD'; end if;
  end if;
  if tg_op = 'INSERT' or new.cooked_time is distinct from old.cooked_time or new.expiry_time is distinct from old.expiry_time then
    if new.expiry_time <= new.cooked_time then raise exception 'EXPIRY_BEFORE_COOKED'; end if;
  end if;
  return new;
end $$;
drop trigger if exists validate_food on public.food_posts;
create trigger validate_food before insert or update on public.food_posts
  for each row execute function public.validate_food_post();
revoke all on function public.validate_food_post() from public, anon, authenticated;
