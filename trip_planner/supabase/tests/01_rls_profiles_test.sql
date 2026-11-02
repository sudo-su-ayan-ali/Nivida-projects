-- pgTAP Test Suite: RLS and Security Assertions
-- File: supabase/tests/01_rls_profiles_test.sql

BEGIN;
SELECT plan(8);

-- Test 1: Check that RLS is enabled on core tables
SELECT ok(
    (SELECT relrowsecurity FROM pg_class WHERE relname = 'profiles'),
    'profiles table must have RLS enabled'
);

SELECT ok(
    (SELECT relrowsecurity FROM pg_class WHERE relname = 'destinations'),
    'destinations table must have RLS enabled'
);

SELECT ok(
    (SELECT relrowsecurity FROM pg_class WHERE relname = 'attractions'),
    'attractions table must have RLS enabled'
);

SELECT ok(
    (SELECT relrowsecurity FROM pg_class WHERE relname = 'enquiries'),
    'enquiries table must have RLS enabled'
);

SELECT ok(
    (SELECT relrowsecurity FROM pg_class WHERE relname = 'itineraries'),
    'itineraries table must have RLS enabled'
);

-- Test 2: Check existence of policies
SELECT ok(
    EXISTS (
        SELECT 1 FROM pg_policies 
        WHERE tablename = 'profiles' 
        AND policyname = 'profiles_select_own_or_admin'
    ),
    'Policy profiles_select_own_or_admin must exist'
);

SELECT ok(
    EXISTS (
        SELECT 1 FROM pg_policies 
        WHERE tablename = 'destinations' 
        AND policyname = 'destinations_public_read'
    ),
    'Policy destinations_public_read must exist'
);

SELECT ok(
    EXISTS (
        SELECT 1 FROM pg_policies 
        WHERE tablename = 'enquiries' 
        AND policyname = 'enquiries_select_participants'
    ),
    'Policy enquiries_select_participants must exist'
);

SELECT * FROM finish();
ROLLBACK;
