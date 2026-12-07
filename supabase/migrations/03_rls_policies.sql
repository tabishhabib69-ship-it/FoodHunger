-- Copy of the migration already applied on the live project. Do not edit.
create or replace function public.is_group_member(gid uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select exists(select 1 from public.group_members where group_id = gid and user_id = auth.uid())
$$;

alter table public.user_profiles enable row level security;
alter table public.food_posts enable row level security;
alter table public.pickup_requests enable row level security;
alter table public.hunger_spots enable row level security;
alter table public.feedback enable row level security;
alter table public.groups enable row level security;
alter table public.group_members enable row level security;
alter table public.group_messages enable row level security;
alter table public.events enable row level security;
alter table public.event_registrations enable row level security;
alter table public.community_posts enable row level security;
alter table public.post_likes enable row level security;
alter table public.post_comments enable row level security;
alter table public.awareness_posts enable row level security;
alter table public.reports enable row level security;
alter table public.notifications enable row level security;

-- user_profiles
create policy profiles_select on public.user_profiles for select to authenticated using (true);
create policy profiles_update on public.user_profiles for update to authenticated
  using (id = auth.uid() or public.is_admin());

-- food_posts
create policy food_select on public.food_posts for select to authenticated using (true);
create policy food_insert on public.food_posts for insert to authenticated with check (donor_id = auth.uid());
create policy food_update on public.food_posts for update to authenticated
  using (donor_id = auth.uid() or receiver_id = auth.uid() or status = 'pending' or public.is_admin());
create policy food_delete on public.food_posts for delete to authenticated
  using (donor_id = auth.uid() or public.is_admin());

-- pickup_requests
create policy req_select on public.pickup_requests for select to authenticated
  using (donor_id = auth.uid() or receiver_id = auth.uid() or public.is_admin());
create policy req_insert on public.pickup_requests for insert to authenticated with check (receiver_id = auth.uid());
create policy req_update on public.pickup_requests for update to authenticated
  using (donor_id = auth.uid() or receiver_id = auth.uid() or public.is_admin());

-- hunger_spots
create policy spots_all on public.hunger_spots for all to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());

-- feedback
create policy fb_select on public.feedback for select to authenticated using (true);
create policy fb_insert on public.feedback for insert to authenticated with check (from_user = auth.uid());

-- groups
create policy groups_select on public.groups for select to authenticated using (true);
create policy groups_insert on public.groups for insert to authenticated with check (creator_id = auth.uid());
create policy groups_update on public.groups for update to authenticated using (creator_id = auth.uid() or public.is_admin());
create policy groups_delete on public.groups for delete to authenticated using (creator_id = auth.uid() or public.is_admin());

-- group_members
create policy gm_select on public.group_members for select to authenticated using (true);
create policy gm_insert on public.group_members for insert to authenticated
  with check (user_id = auth.uid() and exists(
    select 1 from public.groups g where g.id = group_id and (g.is_public or g.creator_id = auth.uid())));
create policy gm_delete on public.group_members for delete to authenticated
  using (user_id = auth.uid() or public.is_admin()
         or exists(select 1 from public.groups g where g.id = group_id and g.creator_id = auth.uid()));

-- group_messages
create policy msg_select on public.group_messages for select to authenticated
  using (public.is_group_member(group_id) or public.is_admin());
create policy msg_insert on public.group_messages for insert to authenticated
  with check (sender_id = auth.uid() and public.is_group_member(group_id));

-- events
create policy ev_select on public.events for select to authenticated using (true);
create policy ev_insert on public.events for insert to authenticated with check (creator_id = auth.uid());
create policy ev_update on public.events for update to authenticated using (creator_id = auth.uid() or public.is_admin());
create policy ev_delete on public.events for delete to authenticated using (creator_id = auth.uid() or public.is_admin());

-- event_registrations
create policy reg_select on public.event_registrations for select to authenticated
  using (user_id = auth.uid() or public.is_admin()
         or exists(select 1 from public.events e where e.id = event_id and e.creator_id = auth.uid()));
create policy reg_insert on public.event_registrations for insert to authenticated with check (user_id = auth.uid());
create policy reg_delete on public.event_registrations for delete to authenticated using (user_id = auth.uid());

-- community posts / likes / comments
create policy posts_select on public.community_posts for select to authenticated using (true);
create policy posts_insert on public.community_posts for insert to authenticated with check (author_id = auth.uid());
create policy posts_update on public.community_posts for update to authenticated using (author_id = auth.uid());
create policy posts_delete on public.community_posts for delete to authenticated using (author_id = auth.uid() or public.is_admin());

create policy likes_select on public.post_likes for select to authenticated using (true);
create policy likes_insert on public.post_likes for insert to authenticated with check (user_id = auth.uid());
create policy likes_delete on public.post_likes for delete to authenticated using (user_id = auth.uid());

create policy comments_select on public.post_comments for select to authenticated using (true);
create policy comments_insert on public.post_comments for insert to authenticated with check (user_id = auth.uid());
create policy comments_delete on public.post_comments for delete to authenticated using (user_id = auth.uid() or public.is_admin());

-- awareness (admin writes, everyone reads)
create policy aw_select on public.awareness_posts for select to authenticated using (true);
create policy aw_insert on public.awareness_posts for insert to authenticated with check (public.is_admin());
create policy aw_update on public.awareness_posts for update to authenticated using (public.is_admin());
create policy aw_delete on public.awareness_posts for delete to authenticated using (public.is_admin());

-- reports (anyone files, admin reviews)
create policy rep_insert on public.reports for insert to authenticated with check (reporter_id = auth.uid());
create policy rep_select on public.reports for select to authenticated using (reporter_id = auth.uid() or public.is_admin());
create policy rep_update on public.reports for update to authenticated using (public.is_admin());
create policy rep_delete on public.reports for delete to authenticated using (public.is_admin());

-- notifications
create policy notif_select on public.notifications for select to authenticated using (user_id = auth.uid() or public.is_admin());
create policy notif_insert on public.notifications for insert to authenticated with check (auth.uid() is not null);
create policy notif_update on public.notifications for update to authenticated using (user_id = auth.uid());;
