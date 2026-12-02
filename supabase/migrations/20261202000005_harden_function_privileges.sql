-- Hardening after the Supabase security advisor review.
-- 1) Nothing in the API is meant for signed-out visitors: revoke EXECUTE on
--    every public function from anon (and PUBLIC). Signed-in users keep the
--    functions they call or that RLS policies use.
-- 2) Trigger functions are never called directly; EXECUTE is only checked when
--    a trigger is created, so revoke it from API roles too.
-- 3) Pin search_path on the two remaining functions.

do $$
declare f record;
begin
  for f in
    select p.oid::regprocedure as sig
    from pg_proc p join pg_namespace n on n.oid = p.pronamespace
    where n.nspname = 'public'
  loop
    execute format('revoke execute on function %s from public, anon', f.sig);
  end loop;
end $$;

revoke execute on function public.handle_new_user() from authenticated;
revoke execute on function public.guard_profile_update() from authenticated;
revoke execute on function public.guard_submission() from authenticated;
revoke execute on function public.after_submission() from authenticated;
revoke execute on function public.on_announcement() from authenticated;
revoke execute on function public.on_homework() from authenticated;
revoke execute on function public.on_graded() from authenticated;
revoke execute on function public.touch_updated_at() from authenticated;

alter function public.normalize_answer(text) set search_path = public;
alter function public.touch_updated_at() set search_path = public;

-- New functions created later should not be callable by anon by default.
alter default privileges in schema public revoke execute on functions from public, anon;
