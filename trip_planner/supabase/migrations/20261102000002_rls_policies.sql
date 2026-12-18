-- Bharat Yatra / Trip Planner Row-Level Security (RLS) Policy Suite
-- Migration: 20261102000002_rls_policies.sql

-- 1. Enable RLS on all tables
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.destinations ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.attractions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.businesses ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.enquiries ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.itineraries ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.itinerary_stops ENABLE ROW LEVEL SECURITY;

-- 2. Profiles Policies
DROP POLICY IF EXISTS "profiles_select_own_or_admin" ON public.profiles;
CREATE POLICY "profiles_select_own_or_admin" ON public.profiles
    FOR SELECT TO authenticated
    USING (auth.uid() = id OR public.is_admin() = true);

DROP POLICY IF EXISTS "profiles_update_own" ON public.profiles;
CREATE POLICY "profiles_update_own" ON public.profiles
    FOR UPDATE TO authenticated
    USING (auth.uid() = id)
    WITH CHECK (auth.uid() = id);

-- 3. Destinations Policies (Public Read, Admin Write)
DROP POLICY IF EXISTS "destinations_public_read" ON public.destinations;
CREATE POLICY "destinations_public_read" ON public.destinations
    FOR SELECT TO anon, authenticated
    USING (is_active = true OR public.is_admin() = true);

DROP POLICY IF EXISTS "destinations_admin_all" ON public.destinations;
CREATE POLICY "destinations_admin_all" ON public.destinations
    FOR ALL TO authenticated
    USING (public.is_admin() = true)
    WITH CHECK (public.is_admin() = true);

-- 4. Attractions Policies (Public Read, Admin Write)
DROP POLICY IF EXISTS "attractions_public_read" ON public.attractions;
CREATE POLICY "attractions_public_read" ON public.attractions
    FOR SELECT TO anon, authenticated
    USING (is_active = true OR public.is_admin() = true);

DROP POLICY IF EXISTS "attractions_admin_all" ON public.attractions;
CREATE POLICY "attractions_admin_all" ON public.attractions
    FOR ALL TO authenticated
    USING (public.is_admin() = true)
    WITH CHECK (public.is_admin() = true);

-- 5. Businesses Policies
DROP POLICY IF EXISTS "businesses_select_policy" ON public.businesses;
CREATE POLICY "businesses_select_policy" ON public.businesses
    FOR SELECT TO anon, authenticated
    USING (is_verified = true OR auth.uid() = owner_id OR public.is_admin() = true);

DROP POLICY IF EXISTS "businesses_insert_owner" ON public.businesses;
CREATE POLICY "businesses_insert_owner" ON public.businesses
    FOR INSERT TO authenticated
    WITH CHECK (auth.uid() = owner_id);

DROP POLICY IF EXISTS "businesses_update_owner_or_admin" ON public.businesses;
CREATE POLICY "businesses_update_owner_or_admin" ON public.businesses
    FOR UPDATE TO authenticated
    USING (auth.uid() = owner_id OR public.is_admin() = true)
    WITH CHECK (auth.uid() = owner_id OR public.is_admin() = true);

-- 6. Enquiries Policies
DROP POLICY IF EXISTS "enquiries_select_participants" ON public.enquiries;
CREATE POLICY "enquiries_select_participants" ON public.enquiries
    FOR SELECT TO authenticated
    USING (
        auth.uid() = customer_id 
        OR auth.uid() IN (SELECT owner_id FROM public.businesses WHERE id = business_id)
        OR public.is_admin() = true
    );

DROP POLICY IF EXISTS "enquiries_insert_customer" ON public.enquiries;
CREATE POLICY "enquiries_insert_customer" ON public.enquiries
    FOR INSERT TO authenticated
    WITH CHECK (auth.uid() = customer_id);

DROP POLICY IF EXISTS "enquiries_update_participants" ON public.enquiries;
CREATE POLICY "enquiries_update_participants" ON public.enquiries
    FOR UPDATE TO authenticated
    USING (
        auth.uid() = customer_id 
        OR auth.uid() IN (SELECT owner_id FROM public.businesses WHERE id = business_id)
        OR public.is_admin() = true
    );

-- 7. Itineraries Policies
DROP POLICY IF EXISTS "itineraries_select_accessible" ON public.itineraries;
CREATE POLICY "itineraries_select_accessible" ON public.itineraries
    FOR SELECT TO authenticated
    USING (
        is_public = true 
        OR auth.uid() = user_id 
        OR public.is_admin() = true
    );

DROP POLICY IF EXISTS "itineraries_insert_owner" ON public.itineraries;
CREATE POLICY "itineraries_insert_owner" ON public.itineraries
    FOR INSERT TO authenticated
    WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "itineraries_modify_owner" ON public.itineraries;
CREATE POLICY "itineraries_modify_owner" ON public.itineraries
    FOR ALL TO authenticated
    USING (auth.uid() = user_id OR public.is_admin() = true)
    WITH CHECK (auth.uid() = user_id OR public.is_admin() = true);

-- 8. Itinerary Stops Policies
DROP POLICY IF EXISTS "itinerary_stops_select_accessible" ON public.itinerary_stops;
CREATE POLICY "itinerary_stops_select_accessible" ON public.itinerary_stops
    FOR SELECT TO authenticated
    USING (
        EXISTS (
            SELECT 1 FROM public.itineraries i 
            WHERE i.id = itinerary_id 
            AND (i.is_public = true OR i.user_id = auth.uid() OR public.is_admin() = true)
        )
    );

DROP POLICY IF EXISTS "itinerary_stops_modify_owner" ON public.itinerary_stops;
CREATE POLICY "itinerary_stops_modify_owner" ON public.itinerary_stops
    FOR ALL TO authenticated
    USING (
        EXISTS (
            SELECT 1 FROM public.itineraries i 
            WHERE i.id = itinerary_id 
            AND (i.user_id = auth.uid() OR public.is_admin() = true)
        )
    )
    WITH CHECK (
        EXISTS (
            SELECT 1 FROM public.itineraries i 
            WHERE i.id = itinerary_id 
            AND (i.user_id = auth.uid() OR public.is_admin() = true)
        )
    );
