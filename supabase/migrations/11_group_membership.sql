-- 11: audience, privacy, area limit, roles, join requests and invites.
alter table public.groups add column if not exists audience text not null default 'everyone' check (audience in ('everyone', 'donors', 'receivers'));
alter table public.groups add column if not exists photo_url text;
alter table public.groups add column if not exists area_lat float8;
alter table public.groups add column if not exists area_lng float8;
alter table public.groups add column if not exists area_km float8 check (area_km > 0);

update public.group_members m set role = 'owner' from public.groups g where g.id = m.group_id and g.creator_id = m.user_id;
alter table public.group_members drop constraint if exists group_members_role_check;
alter table public.group_members add constraint group_members_role_check check (role in ('owner', 'admin', 'member'));

alter table public.group_messages add column if not exists kind text not null default 'text' check (kind in ('text', 'image', 'voice', 'system'));
alter table public.group_messages add column if not exists media_url text;
alter table public.group_messages add column if not exists duration_ms int;

create table if not exists public.group_join_requests (
  id uuid primary key default gen_random_uuid(),
  group_id uuid not null references public.groups(id) on delete cascade,
  user_id uuid not null references public.user_profiles(id) on delete cascade,
  kind text not null check (kind in ('request', 'invite')),
  status text not null default 'pending' check (status in ('pending', 'approved', 'rejected')),
  created_at timestamptz not null default now(),
  unique (group_id, user_id)
);
alter table public.group_join_requests enable row level security;

create or replace function public.is_group_manager(gid uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select exists(select 1 from public.group_members where group_id = gid and user_id = auth.uid() and role in ('owner', 'admin'))
$$;

drop policy if exists gjr_select on public.group_join_requests;
create policy gjr_select on public.group_join_requests for select to authenticated
  using (user_id = auth.uid() or public.is_group_manager(group_id));
revoke insert, update, delete on public.group_join_requests from anon, authenticated;

-- Raises when the user does not match the group's audience or area.
create or replace function public.check_group_eligible(gid uuid, uid uuid) returns void
language plpgsql stable security definer set search_path = public as $$
declare g public.groups; u public.user_profiles;
begin
  select * into g from public.groups where id = gid;
  select * into u from public.user_profiles where id = uid;
  if g.id is null or u.id is null or u.is_blocked then raise exception 'NOT_ALLOWED'; end if;
  if (g.audience = 'donors' and u.role <> 'donor') or (g.audience = 'receivers' and u.role <> 'receiver') then
    raise exception 'WRONG_AUDIENCE';
  end if;
  if g.area_km is not null then
    if not public.real_point(u.lat, u.lng) then raise exception 'LOCATION_REQUIRED'; end if;
    if public.distance_km(u.lat, u.lng, g.area_lat, g.area_lng) > g.area_km then raise exception 'OUTSIDE_AREA'; end if;
  end if;
end $$;
revoke all on function public.check_group_eligible(uuid,uuid) from public, anon, authenticated;

create or replace function public.add_group_owner() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if new.creator_id is not null then
    insert into public.group_members(group_id, user_id, role) values (new.id, new.creator_id, 'owner')
    on conflict (group_id, user_id) do update set role = 'owner';
  end if;
  return new;
end $$;
drop trigger if exists group_owner on public.groups;
create trigger group_owner after insert on public.groups for each row execute function public.add_group_owner();

create or replace function public.group_system_message() returns trigger
language plpgsql security definer set search_path = public as $$
declare gid uuid; uid uuid; who text;
begin
  if tg_op = 'INSERT' then gid := new.group_id; uid := new.user_id; else gid := old.group_id; uid := old.user_id; end if;
  select full_name into who from public.user_profiles where id = uid;
  if exists(select 1 from public.groups where id = gid) then
    insert into public.group_messages(group_id, sender_id, sender_name, content, kind)
    values (gid, null, who, case when tg_op = 'INSERT' then 'joined' else 'left' end, 'system');
  end if;
  return null;
end $$;
drop trigger if exists group_member_message on public.group_members;
create trigger group_member_message after insert or delete on public.group_members for each row execute function public.group_system_message();

create or replace function public.join_group(p_group uuid) returns text
language plpgsql security definer set search_path = public as $$
declare g public.groups; r record;
begin
  perform public.check_group_eligible(p_group, auth.uid());
  select * into g from public.groups where id = p_group;
  if exists(select 1 from public.group_members where group_id = p_group and user_id = auth.uid()) then return 'joined'; end if;
  if g.is_public or exists(select 1 from public.group_join_requests where group_id = p_group and user_id = auth.uid() and kind = 'invite' and status = 'pending') then
    insert into public.group_members(group_id, user_id, role) values (p_group, auth.uid(), 'member');
    update public.group_join_requests set status = 'approved' where group_id = p_group and user_id = auth.uid();
    return 'joined';
  end if;
  insert into public.group_join_requests(group_id, user_id, kind) values (p_group, auth.uid(), 'request')
  on conflict (group_id, user_id) do update set kind = 'request', status = 'pending', created_at = now();
  for r in select user_id from public.group_members where group_id = p_group and role in ('owner', 'admin') loop
    perform public.notify_user(r.user_id, 'Join request', 'Someone asked to join ' || g.name, 'group', 'group_info', p_group);
  end loop;
  return 'requested';
end $$;

create or replace function public.invite_to_group(p_group uuid, p_user uuid) returns void
language plpgsql security definer set search_path = public as $$
declare g public.groups;
begin
  if not public.is_group_manager(p_group) then raise exception 'NOT_ALLOWED'; end if;
  perform public.check_group_eligible(p_group, p_user);
  select * into g from public.groups where id = p_group;
  if exists(select 1 from public.group_members where group_id = p_group and user_id = p_user) then raise exception 'ALREADY_MEMBER'; end if;
  insert into public.group_join_requests(group_id, user_id, kind) values (p_group, p_user, 'invite')
  on conflict (group_id, user_id) do update set kind = 'invite', status = 'pending', created_at = now();
  perform public.notify_user(p_user, 'Group invitation', 'You are invited to join ' || g.name, 'group', 'group_info', p_group);
end $$;

-- Managers answer join requests; the invited person answers invites.
create or replace function public.respond_group_request(p_id uuid, p_approve boolean) returns void
language plpgsql security definer set search_path = public as $$
declare q public.group_join_requests; g public.groups;
begin
  select * into q from public.group_join_requests where id = p_id and status = 'pending' for update;
  if q.id is null then raise exception 'REQUEST_CLOSED'; end if;
  if (q.kind = 'request' and not public.is_group_manager(q.group_id)) or (q.kind = 'invite' and q.user_id <> auth.uid()) then
    raise exception 'NOT_ALLOWED';
  end if;
  select * into g from public.groups where id = q.group_id;
  if p_approve then
    perform public.check_group_eligible(q.group_id, q.user_id);
    insert into public.group_members(group_id, user_id, role) values (q.group_id, q.user_id, 'member') on conflict do nothing;
  end if;
  update public.group_join_requests set status = case when p_approve then 'approved' else 'rejected' end where id = q.id;
  if q.kind = 'request' then
    perform public.notify_user(q.user_id, case when p_approve then 'Join request approved' else 'Join request rejected' end,
      g.name, 'group', 'group_info', q.group_id);
  end if;
end $$;

create or replace function public.leave_group(p_group uuid) returns void
language plpgsql security definer set search_path = public as $$
begin
  if exists(select 1 from public.group_members where group_id = p_group and user_id = auth.uid() and role = 'owner') then
    raise exception 'OWNER_CANNOT_LEAVE';
  end if;
  delete from public.group_members where group_id = p_group and user_id = auth.uid();
end $$;

create or replace function public.remove_member(p_group uuid, p_user uuid) returns void
language plpgsql security definer set search_path = public as $$
declare mine text; theirs text;
begin
  select role into mine from public.group_members where group_id = p_group and user_id = auth.uid();
  select role into theirs from public.group_members where group_id = p_group and user_id = p_user;
  if theirs is null then return; end if;
  if not (public.is_admin() or coalesce((mine = 'owner' and theirs <> 'owner') or (mine = 'admin' and theirs = 'member'), false)) then
    raise exception 'NOT_ALLOWED';
  end if;
  delete from public.group_members where group_id = p_group and user_id = p_user;
end $$;

create or replace function public.set_member_role(p_group uuid, p_user uuid, p_role text) returns void
language plpgsql security definer set search_path = public as $$
begin
  if p_role not in ('admin', 'member') or not exists(
    select 1 from public.group_members where group_id = p_group and user_id = auth.uid() and role = 'owner') then
    raise exception 'NOT_ALLOWED';
  end if;
  update public.group_members set role = p_role where group_id = p_group and user_id = p_user and role <> 'owner';
end $$;

-- Name search, or an exact email address. Emails are never returned.
create or replace function public.search_users(p_query text)
returns table(id uuid, full_name text, role text, avatar_url text)
language sql stable security definer set search_path = public as $$
  select u.id, u.full_name, u.role, u.avatar_url from public.user_profiles u
   where length(trim(p_query)) >= 3 and u.id <> auth.uid() and not u.is_blocked and u.role <> 'admin'
     and (position(lower(trim(p_query)) in lower(u.full_name)) > 0 or lower(u.email) = lower(trim(p_query)))
   order by u.full_name limit 10
$$;

drop policy if exists gm_insert on public.group_members;
drop policy if exists gm_delete on public.group_members;
revoke insert, update, delete on public.group_members from anon, authenticated;
drop policy if exists msg_insert on public.group_messages;
create policy msg_insert on public.group_messages for insert to authenticated
  with check (sender_id = auth.uid() and kind <> 'system' and public.is_group_member(group_id));

do $$
declare fn text;
begin
  foreach fn in array array['is_group_manager(uuid)', 'join_group(uuid)', 'invite_to_group(uuid,uuid)', 'respond_group_request(uuid,boolean)',
    'leave_group(uuid)', 'remove_member(uuid,uuid)', 'set_member_role(uuid,uuid,text)', 'search_users(text)'] loop
    execute format('revoke all on function public.%s from public, anon', fn);
    execute format('grant execute on function public.%s to authenticated', fn);
  end loop;
end $$;
revoke all on function public.add_group_owner() from public, anon, authenticated;
revoke all on function public.group_system_message() from public, anon, authenticated;

alter publication supabase_realtime add table public.group_join_requests;

-- Group admins may edit the group too (deleting stays with the owner). The owner never changes.
drop policy if exists groups_update on public.groups;
create policy groups_update on public.groups for update to authenticated
  using (creator_id = auth.uid() or public.is_group_manager(id) or public.is_admin())
  with check (creator_id = auth.uid() or public.is_group_manager(id) or public.is_admin());

create or replace function public.keep_group_creator() returns trigger
language plpgsql set search_path = public as $$
begin
  if new.creator_id is not null then new.creator_id := old.creator_id; end if;
  return new;
end $$;
drop trigger if exists group_keep_creator on public.groups;
create trigger group_keep_creator before update on public.groups for each row execute function public.keep_group_creator();
