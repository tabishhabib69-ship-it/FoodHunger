-- Behaviour tests for migrations 07-12. Any failed check aborts the script.
\set ON_ERROR_STOP on

create function public.expect_error(sql text, code text) returns void language plpgsql as $$
begin
  begin
    execute sql;
  exception when others then
    if position(code in sqlerrm) > 0 then raise notice 'PASS error % : %', code, sql; return; end if;
    raise exception 'FAIL wanted % got "%" for %', code, sqlerrm, sql;
  end;
  raise exception 'FAIL no error (wanted %) for %', code, sql;
end $$;
create function public.expect(ok boolean, label text) returns void language plpgsql as $$
begin
  if ok is not true then raise exception 'FAIL %', label; end if;
  raise notice 'PASS %', label;
end $$;
grant execute on function public.expect_error(text, text), public.expect(boolean, text) to authenticated;

-- d = donor, near = receiver ~2 km away, far = receiver ~40 km away, other = second near receiver
insert into auth.users values
 ('00000000-0000-0000-0000-00000000000d', 'donor@test.local', '{"full_name":"Dana","role":"donor","phone":"111"}'),
 ('00000000-0000-0000-0000-00000000000a', 'near@test.local', '{"full_name":"Nadia","role":"receiver","phone":"222"}'),
 ('00000000-0000-0000-0000-00000000000b', 'far@test.local', '{"full_name":"Farid","role":"receiver","phone":"333"}'),
 ('00000000-0000-0000-0000-00000000000c', 'other@test.local', '{"full_name":"Omar","role":"receiver","phone":"444"}');
update public.user_profiles set lat = 30.6700, lng = 73.1100 where full_name = 'Dana';
update public.user_profiles set lat = 30.6850, lng = 73.1200 where full_name = 'Nadia';
update public.user_profiles set lat = 31.0000, lng = 73.2500 where full_name = 'Farid';
update public.user_profiles set lat = 30.6750, lng = 73.1150 where full_name = 'Omar';

set role authenticated;
set request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000d';
select expect_error($q$insert into food_posts(donor_id,meal_name,cooked_time,expiry_time,donor_lat,donor_lng)
  values (auth.uid(),'x',now(),now()+interval '1h',33.7715,72.7511)$q$, 'PICKUP_LOCATION_REQUIRED');
select expect_error($q$insert into food_posts(donor_id,meal_name,cooked_time,expiry_time,donor_lat,donor_lng)
  values (auth.uid(),'x',now()+interval '2h',now()+interval '3h',30.67,73.11)$q$, 'COOKED_IN_FUTURE');
select expect_error($q$insert into food_posts(donor_id,meal_name,cooked_time,expiry_time,donor_lat,donor_lng)
  values (auth.uid(),'x',now()-interval '2h',now()-interval '3h',30.67,73.11)$q$, 'EXPIRY_BEFORE_COOKED');
insert into food_posts(id,donor_id,meal_name,cooked_time,expiry_time,donor_lat,donor_lng) values
 ('10000000-0000-0000-0000-000000000001', auth.uid(), 'Rice', now()-interval '20h', now()+interval '2h', 30.67, 73.11),
 ('10000000-0000-0000-0000-000000000002', auth.uid(), 'Roti', now(), now()+interval '2h', 30.67, 73.11);

set request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000b';
select expect_error($q$select create_request('10000000-0000-0000-0000-000000000001')$q$, 'OUT_OF_RANGE');
-- a saved Hungerspot wins over coordinates sent by the client
select expect_error($q$select create_request('10000000-0000-0000-0000-000000000001', 30.67, 73.11)$q$, 'OUT_OF_RANGE');
select expect_error($q$insert into pickup_requests(food_id,donor_id,receiver_id,expires_at)
  values ('10000000-0000-0000-0000-000000000001','00000000-0000-0000-0000-00000000000d',auth.uid(),now())$q$, 'permission denied');
select expect((select count(*) from user_profiles) = 4, 'public profile columns readable');
select expect_error($q$select phone from user_profiles$q$, 'permission denied');
select expect((select phone from my_profile()) = '333', 'own phone readable');
update food_posts set quantity = 99 where id = '10000000-0000-0000-0000-000000000002';
select expect((select quantity from food_posts where meal_name = 'Roti') = 1, 'stranger cannot edit a donation');
select expect_error($q$insert into notifications(user_id,title) values ('00000000-0000-0000-0000-00000000000d','spam')$q$, 'row-level security');

set request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000a';
select set_config('test.req', create_request('10000000-0000-0000-0000-000000000001')::text, false);
select expect((select status from food_posts where meal_name = 'Rice') = 'in_progress', 'food claimed');
select expect((select phone from request_contact(current_setting('test.req')::uuid)) is null, 'phone hidden before accept');
select expect_error(format($q$insert into request_messages(request_id,sender_id,body) values (%L,auth.uid(),'hi')$q$, current_setting('test.req')), 'row-level security');
set request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000c';
select expect_error($q$select create_request('10000000-0000-0000-0000-000000000001')$q$, 'FOOD_UNAVAILABLE');

set request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000d';
select expect((select count(*) from notifications where type = 'request') = 1, 'donor notified');
select expect_error($q$update food_posts set quantity = 5 where id = '10000000-0000-0000-0000-000000000001'$q$, 'DONATION_CLOSED');
select expect_error($q$update food_posts set status = 'received' where id = '10000000-0000-0000-0000-000000000002'$q$, 'NOT_ALLOWED');
select respond_request(current_setting('test.req')::uuid, true);
select expect((select phone from request_contact(current_setting('test.req')::uuid)) = '222', 'phone shared after accept');
select expect_error(format('select mark_received(%L)', current_setting('test.req')), 'NOT_ALLOWED');
insert into request_messages(request_id,sender_id,body) values (current_setting('test.req')::uuid, auth.uid(), 'come now');
select expect_error($q$select cancel_donation('10000000-0000-0000-0000-000000000001')$q$, 'REASON_REQUIRED');

set request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000c';
select expect((select count(*) from request_messages) = 0, 'outsider cannot read chat');
select expect_error(format($q$insert into live_locations(request_id,lat,lng) values (%L,1,1)$q$, current_setting('test.req')), 'row-level security');
select set_config('realtime.topic', 'call:' || current_setting('test.req'), false);
select expect_error($q$insert into realtime.messages(topic) values ('x')$q$, 'permission denied');

set request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000a';
insert into storage.objects(bucket_id,name) values ('chat-media', 'request/' || current_setting('test.req') || '/a.jpg');
select mark_messages_read(current_setting('test.req')::uuid);
select expect((select read_at is not null from request_messages limit 1), 'message marked read');
select confirm_receiver_spot(current_setting('test.req')::uuid, 30.685, 73.12, 'x');
insert into live_locations(request_id,lat,lng) values (current_setting('test.req')::uuid, 30.68, 73.115);
select mark_received(current_setting('test.req')::uuid);
select expect((select count(*) from live_locations) = 0, 'location removed on completion');
select expect((select status from food_posts where meal_name = 'Rice') = 'received', 'food received');
select expect((select count(*) from request_messages) = 1, 'chat still readable after completion');
select expect_error(format($q$insert into request_messages(request_id,sender_id,body) values (%L,auth.uid(),'late')$q$, current_setting('test.req')), 'row-level security');
insert into feedback(request_id,from_user,to_user,rating) values (current_setting('test.req')::uuid, auth.uid(), '00000000-0000-0000-0000-00000000000d', 5);
select expect_error($q$insert into feedback(from_user,to_user,rating) values (auth.uid(),'00000000-0000-0000-0000-00000000000d',1)$q$, 'row-level security');

-- decline and timeout
select set_config('test.req2', create_request('10000000-0000-0000-0000-000000000002')::text, false);
set request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000d';
select respond_request(current_setting('test.req2')::uuid, false, 'sorry');
select expect((select status from food_posts where meal_name = 'Roti') = 'pending', 'declined food is pending again');
set request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000a';
select set_config('test.req3', create_request('10000000-0000-0000-0000-000000000002')::text, false);
reset role;
update pickup_requests set expires_at = now() - interval '1s' where id = current_setting('test.req3')::uuid;
select expire_stale_requests();
select expect((select status from pickup_requests where id = current_setting('test.req3')::uuid) = 'expired', 'cron expires request');
select expect((select status from food_posts where meal_name = 'Roti') = 'pending', 'expired food is pending again');
set role authenticated;

-- groups
set request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000d';
insert into groups(id,name,creator_id,is_public,audience) values ('20000000-0000-0000-0000-000000000001','Donor club',auth.uid(),true,'donors');
insert into groups(id,name,creator_id,is_public,audience,area_lat,area_lng,area_km) values ('20000000-0000-0000-0000-000000000002','Local private',auth.uid(),false,'everyone',30.67,73.11,10);
select expect((select role from group_members where group_id = '20000000-0000-0000-0000-000000000001') = 'owner', 'creator is owner');
select expect_error($q$select leave_group('20000000-0000-0000-0000-000000000001')$q$, 'OWNER_CANNOT_LEAVE');
set request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000a';
select expect_error($q$select join_group('20000000-0000-0000-0000-000000000001')$q$, 'WRONG_AUDIENCE');
select expect_error($q$insert into group_members(group_id,user_id) values ('20000000-0000-0000-0000-000000000002',auth.uid())$q$, 'permission denied');
select expect(join_group('20000000-0000-0000-0000-000000000002') = 'requested', 'private group creates a request');
select expect((select count(*) from group_messages) = 0, 'non-member cannot read group chat');
set request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000b';
select expect_error($q$select join_group('20000000-0000-0000-0000-000000000002')$q$, 'OUTSIDE_AREA');
select expect_error($q$select remove_member('20000000-0000-0000-0000-000000000002','00000000-0000-0000-0000-00000000000d')$q$, 'NOT_ALLOWED');
set request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000d';
select respond_group_request((select id from group_join_requests where group_id = '20000000-0000-0000-0000-000000000002' limit 1), true);
select expect((select count(*) from group_members where group_id = '20000000-0000-0000-0000-000000000002') = 2, 'request approved');
select expect((select count(*) from group_messages where kind = 'system' and group_id = '20000000-0000-0000-0000-000000000002') = 2, 'system messages');
select expect((select count(*) from search_users('near@test.local')) = 1, 'search by exact email');
select invite_to_group('20000000-0000-0000-0000-000000000002', '00000000-0000-0000-0000-00000000000c');
set request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000c';
select expect(join_group('20000000-0000-0000-0000-000000000002') = 'joined', 'invited user joins private group');
select leave_group('20000000-0000-0000-0000-000000000002');

-- group admins may edit, plain members may not
set request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000a';
update groups set name = 'Renamed by member' where id = '20000000-0000-0000-0000-000000000002';
select expect((select name from groups where id = '20000000-0000-0000-0000-000000000002') = 'Local private', 'member cannot edit group');
set request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000d';
select set_member_role('20000000-0000-0000-0000-000000000002', '00000000-0000-0000-0000-00000000000a', 'admin');
set request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000a';
update groups set name = 'Renamed by admin', creator_id = auth.uid() where id = '20000000-0000-0000-0000-000000000002';
select expect((select name = 'Renamed by admin' and creator_id = '00000000-0000-0000-0000-00000000000d'
  from groups where id = '20000000-0000-0000-0000-000000000002'), 'admin edits group but owner is unchanged');

-- events
set request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000a';
select expect_error($q$insert into events(title,event_date,creator_id) values ('x',now()+interval '1d',auth.uid())$q$, 'row-level security');
set request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000d';
insert into events(id,title,event_date,creator_id,capacity) values ('30000000-0000-0000-0000-000000000001','Iftar',now()+interval '1d',auth.uid(),1);
set request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000a';
insert into event_registrations(event_id,user_id) values ('30000000-0000-0000-0000-000000000001',auth.uid());
set request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000c';
select expect_error($q$insert into event_registrations(event_id,user_id) values ('30000000-0000-0000-0000-000000000001',auth.uid())$q$, 'EVENT_FULL');
set request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000d';
delete from events where id = '30000000-0000-0000-0000-000000000001';
set request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000a';
select expect((select count(*) from notifications where title = 'Event cancelled') = 1, 'registrant told about deleted event');

reset role;
\echo ALL RULE TESTS PASSED
