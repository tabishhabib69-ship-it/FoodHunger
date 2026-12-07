-- 10: donor/receiver chat, private media bucket, call signalling.
create table if not exists public.request_messages (
  id uuid primary key default gen_random_uuid(),
  request_id uuid not null references public.pickup_requests(id) on delete cascade,
  sender_id uuid not null references public.user_profiles(id) on delete cascade,
  kind text not null default 'text' check (kind in ('text', 'voice', 'image')),
  body text,
  media_url text,
  duration_ms int,
  created_at timestamptz not null default now(),
  read_at timestamptz
);
create index if not exists request_messages_idx on public.request_messages(request_id, created_at);
alter table public.request_messages enable row level security;

create or replace function public.is_request_party(p_request uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select exists(select 1 from public.pickup_requests where id = p_request and auth.uid() in (donor_id, receiver_id))
$$;
create or replace function public.is_request_open(p_request uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select exists(select 1 from public.pickup_requests where id = p_request and status = 'accepted' and auth.uid() in (donor_id, receiver_id))
$$;
create or replace function public.safe_uuid(t text) returns uuid language plpgsql immutable as $$
begin return t::uuid; exception when others then return null; end $$;

drop policy if exists rm_select on public.request_messages;
create policy rm_select on public.request_messages for select to authenticated using (public.is_request_party(request_id));
drop policy if exists rm_insert on public.request_messages;
create policy rm_insert on public.request_messages for insert to authenticated
  with check (sender_id = auth.uid() and read_at is null and public.is_request_open(request_id));
revoke update, delete on public.request_messages from anon, authenticated;

create or replace function public.mark_messages_read(p_request uuid) returns void
language sql security definer set search_path = public as $$
  update public.request_messages set read_at = now()
   where request_id = p_request and read_at is null and sender_id <> auth.uid() and public.is_request_party(p_request);
$$;

-- One "new message" notification until the earlier one is read.
create or replace function public.notify_chat() returns trigger
language plpgsql security definer set search_path = public as $$
declare other uuid;
begin
  select case when donor_id = new.sender_id then receiver_id else donor_id end into other
    from public.pickup_requests where id = new.request_id;
  if not exists(select 1 from public.notifications where user_id = other and type = 'chat' and ref_id = new.request_id and not is_read) then
    perform public.notify_user(other, 'New message', 'You have a new chat message.', 'chat', 'chat', new.request_id);
  end if;
  return new;
end $$;
drop trigger if exists chat_notify on public.request_messages;
create trigger chat_notify after insert on public.request_messages for each row execute function public.notify_chat();

create or replace function public.ring_call(p_request uuid) returns void
language plpgsql security definer set search_path = public as $$
declare r public.pickup_requests;
begin
  select * into r from public.pickup_requests where id = p_request;
  if r.id is null or r.status <> 'accepted' or auth.uid() not in (r.donor_id, r.receiver_id) then raise exception 'NOT_ALLOWED'; end if;
  perform public.notify_user(case when auth.uid() = r.donor_id then r.receiver_id else r.donor_id end,
    'Incoming call', 'Tap to answer.', 'call', 'call', r.id);
end $$;

do $$
declare fn text;
begin
  foreach fn in array array['is_request_party(uuid)', 'is_request_open(uuid)', 'mark_messages_read(uuid)', 'ring_call(uuid)'] loop
    execute format('revoke all on function public.%s from public, anon', fn);
    execute format('grant execute on function public.%s to authenticated', fn);
  end loop;
end $$;
revoke all on function public.notify_chat() from public, anon, authenticated;

alter publication supabase_realtime add table public.request_messages;

-- Private bucket. Paths: request/<request_id>/<file> and group/<group_id>/<file>.
insert into storage.buckets (id, name, public) values ('chat-media', 'chat-media', false) on conflict (id) do nothing;
drop policy if exists "chat media read" on storage.objects;
create policy "chat media read" on storage.objects for select to authenticated using (
  bucket_id = 'chat-media' and (
    ((storage.foldername(name))[1] = 'request' and public.is_request_party(public.safe_uuid((storage.foldername(name))[2]))) or
    ((storage.foldername(name))[1] = 'group' and public.is_group_member(public.safe_uuid((storage.foldername(name))[2])))));
drop policy if exists "chat media write" on storage.objects;
create policy "chat media write" on storage.objects for insert to authenticated with check (
  bucket_id = 'chat-media' and (
    ((storage.foldername(name))[1] = 'request' and public.is_request_open(public.safe_uuid((storage.foldername(name))[2]))) or
    ((storage.foldername(name))[1] = 'group' and public.is_group_member(public.safe_uuid((storage.foldername(name))[2])))));

-- Private realtime channels "call:<request_id>" for WebRTC signalling.
drop policy if exists "call signalling read" on realtime.messages;
create policy "call signalling read" on realtime.messages for select to authenticated using (
  split_part(realtime.topic(), ':', 1) = 'call' and public.is_request_open(public.safe_uuid(split_part(realtime.topic(), ':', 2))));
drop policy if exists "call signalling write" on realtime.messages;
create policy "call signalling write" on realtime.messages for insert to authenticated with check (
  split_part(realtime.topic(), ':', 1) = 'call' and public.is_request_open(public.safe_uuid(split_part(realtime.topic(), ':', 2))));
