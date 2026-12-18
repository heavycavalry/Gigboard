-- =====================================================
-- PROFILES
-- =====================================================

-- Active members can view profiles of people
-- belonging to the same band.
CREATE POLICY "Active band members can view team profiles"
    ON public.profiles
    FOR SELECT
    TO authenticated
    USING (
    id = (SELECT auth.uid())
        OR EXISTS (SELECT 1
                   FROM public.band_members AS viewer
                            JOIN public.band_members AS target
                                 ON target.band_id = viewer.band_id
                   WHERE viewer.user_id = (SELECT auth.uid())
                     AND viewer.status = 'active'
                     AND target.user_id = profiles.id)
    );

-- Users can update their own profile.
CREATE POLICY "Users can update own profile"
    ON public.profiles
    FOR UPDATE
    TO authenticated
    USING (id = (SELECT auth.uid()))
    WITH CHECK (id = (SELECT auth.uid()));


-- =====================================================
-- BANDS
-- =====================================================

-- Active members can view their bands.
CREATE POLICY "Active members can view their bands"
    ON public.bands
    FOR SELECT
    TO authenticated
    USING (
    public.is_active_band_member(id)
    );


-- =====================================================
-- BAND MEMBERS
-- =====================================================

-- Active members can view all memberships in their band,
-- including inactive memberships.
CREATE POLICY "Active members can view band memberships"
    ON public.band_members
    FOR SELECT
    TO authenticated
    USING (
    public.is_active_band_member(band_id)
    );
