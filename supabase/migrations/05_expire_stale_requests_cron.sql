-- Copy of the migration already applied on the live project. Do not edit.
create or replace function public.expire_stale_requests() returns void
language plpgsql security definer set search_path = public as $$
begin
  with expired as (
    update public.pickup_requests
       set status = 'expired'
     where status = 'pending' and expires_at < now()
    returning food_id
  )
  update public.food_posts f
     set status = 'pending', receiver_id = null, receiver_name = null
    from expired e
   where f.id = e.food_id and f.status = 'in_progress';
end $$;

revoke all on function public.expire_stale_requests() from public, anon, authenticated;

create extension if not exists pg_cron;
select cron.schedule('expire-stale-requests', '* * * * *', $$select public.expire_stale_requests()$$);;
