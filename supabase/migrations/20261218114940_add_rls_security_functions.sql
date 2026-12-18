-- Function: Check whether the current user is an active member of a band.
create or replace function public.is_active_band_member(
    p_band_id uuid
)
    returns boolean
    language sql
    security definer
    set search_path = ''
as
$$
select exists (select 1
               from public.band_members bm
               where bm.band_id = p_band_id
                 and bm.user_id = (select auth.uid())
                 and bm.status = 'active');
$$;

-- Function: Check whether the current user is an active band admin.
create or replace function public.is_band_admin(
    p_band_id uuid
)
    returns boolean
    language sql
    security definer
    set search_path = ''
as
$$
select exists (select 1
               from public.band_members bm
               where bm.band_id = p_band_id
                 and bm.user_id = (select auth.uid())
                 and bm.role = 'admin'
                 and bm.status = 'active');
$$;

-- Restrict function execution to authenticated users.
revoke execute on function public.is_active_band_member(uuid)
    from public, anon;

revoke execute on function public.is_band_admin(uuid)
    from public, anon;

grant execute on function public.is_active_band_member(uuid)
    to authenticated;

grant execute on function public.is_band_admin(uuid)
    to authenticated;
