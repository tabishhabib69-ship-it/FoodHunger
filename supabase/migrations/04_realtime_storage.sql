-- Copy of the migration already applied on the live project. Do not edit.
alter publication supabase_realtime add table
  public.food_posts, public.pickup_requests, public.groups, public.group_members,
  public.group_messages, public.events, public.event_registrations,
  public.awareness_posts, public.notifications;

insert into storage.buckets (id, name, public) values ('images', 'images', true)
  on conflict (id) do nothing;

create policy "images public read" on storage.objects for select using (bucket_id = 'images');
create policy "images upload" on storage.objects for insert to authenticated with check (bucket_id = 'images');;
