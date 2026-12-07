-- Copy of the migration already applied on the live project. Do not edit.
-- trigger-only functions: nobody needs to call them through the API
revoke all on function public.handle_new_user() from public, anon, authenticated;
revoke all on function public.protect_profile_fields() from public, anon, authenticated;

-- RLS helper functions: only signed-in users need them
revoke all on function public.is_admin() from public, anon;
revoke all on function public.is_group_member(uuid) from public, anon;
grant execute on function public.is_admin() to authenticated;
grant execute on function public.is_group_member(uuid) to authenticated;;
