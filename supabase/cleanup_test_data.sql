-- OPTIONAL, run by hand: removes the tester's rows (names starting with "TEST").
-- Step 1: run only the SELECT and check that every row listed really is test data.
select 'food' as kind, id, meal_name as name from public.food_posts where meal_name like 'TEST %'
union all select 'post', id, left(content, 60) from public.community_posts where content like 'TEST %'
union all select 'group', id, name from public.groups where name like 'TEST %'
union all select 'event', id, title from public.events where title like 'TEST %';

-- Step 2: when the list is right, remove the comment markers and run.
-- This cannot be undone. Linked rows (requests, comments, members, registrations) go with them
-- where the database cascades.
-- begin;
-- delete from public.food_posts where meal_name like 'TEST %';
-- delete from public.community_posts where content like 'TEST %';
-- delete from public.groups where name like 'TEST %';
-- delete from public.events where title like 'TEST %';
-- commit;
