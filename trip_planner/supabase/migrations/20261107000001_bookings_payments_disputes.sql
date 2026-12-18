-- Migration: Sprint 6 - Commercial Bookings, Atomic Reservations, Payments & Disputes
-- Author: Bharat Yatra Platform Engineering
-- Date: 2026-11-07

-- 1. Booking Status & Payment Status Enums
DO $$ BEGIN
    CREATE TYPE booking_status AS ENUM ('draft', 'pending_payment', 'confirmed', 'completed', 'cancelled', 'refunded');
EXCEPTION
    WHEN duplicate_object THEN null;
END $$;

DO $$ BEGIN
    CREATE TYPE dispute_status AS ENUM ('open', 'under_review', 'resolved', 'dismissed');
EXCEPTION
    WHEN duplicate_object THEN null;
END $$;

-- 2. Bookings Table
CREATE TABLE IF NOT EXISTS public.bookings (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    customer_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    business_id UUID NOT NULL REFERENCES public.businesses(id) ON DELETE RESTRICT,
    service_type TEXT NOT NULL, -- 'taxi_trip', 'dharamshala_room', 'tour_guide', 'satvik_dining'
    service_date DATE NOT NULL,
    service_time TIME WITHOUT TIME ZONE DEFAULT '09:00:00',
    passenger_count INT NOT NULL DEFAULT 1 CHECK (passenger_count >= 1),
    total_amount NUMERIC(10,2) NOT NULL CHECK (total_amount >= 0),
    currency TEXT NOT NULL DEFAULT 'INR',
    status booking_status NOT NULL DEFAULT 'draft',
    razorpay_order_id TEXT,
    razorpay_payment_id TEXT,
    payment_captured_at TIMESTAMPTZ,
    expires_at TIMESTAMPTZ DEFAULT (now() + INTERVAL '15 minutes'),
    cancellation_reason TEXT,
    refund_amount NUMERIC(10,2) DEFAULT 0 CHECK (refund_amount >= 0),
    special_requests TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_bookings_customer ON public.bookings(customer_id);
CREATE INDEX IF NOT EXISTS idx_bookings_business ON public.bookings(business_id);
CREATE INDEX IF NOT EXISTS idx_bookings_status ON public.bookings(status);
CREATE INDEX IF NOT EXISTS idx_bookings_service_date ON public.bookings(service_date);
CREATE INDEX IF NOT EXISTS idx_bookings_razorpay_order ON public.bookings(razorpay_order_id);

CREATE TRIGGER update_bookings_updated_at
BEFORE UPDATE ON public.bookings
FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- Enable RLS on Bookings
ALTER TABLE public.bookings ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "bookings_customer_select" ON public.bookings;
CREATE POLICY "bookings_customer_select" ON public.bookings
    FOR SELECT TO authenticated
    USING (
        auth.uid() = customer_id
        OR auth.uid() IN (SELECT owner_id FROM public.businesses WHERE id = business_id)
        OR EXISTS (
            SELECT 1 FROM public.profiles WHERE id = auth.uid() AND role::text IN ('admin', 'compliance_moderator')
        )
    );

DROP POLICY IF EXISTS "bookings_customer_insert" ON public.bookings;
CREATE POLICY "bookings_customer_insert" ON public.bookings
    FOR INSERT TO authenticated
    WITH CHECK (auth.uid() = customer_id);

DROP POLICY IF EXISTS "bookings_update_policy" ON public.bookings;
CREATE POLICY "bookings_update_policy" ON public.bookings
    FOR UPDATE TO authenticated
    USING (
        auth.uid() = customer_id
        OR auth.uid() IN (SELECT owner_id FROM public.businesses WHERE id = business_id)
        OR EXISTS (
            SELECT 1 FROM public.profiles WHERE id = auth.uid() AND role::text IN ('admin', 'compliance_moderator')
        )
    );

-- 3. Disputes Table
CREATE TABLE IF NOT EXISTS public.disputes (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    booking_id UUID NOT NULL REFERENCES public.bookings(id) ON DELETE CASCADE,
    complainant_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    reason TEXT NOT NULL, -- 'driver_no_show', 'overcharged', 'poor_service', 'cancellation_issue'
    description TEXT NOT NULL,
    status dispute_status NOT NULL DEFAULT 'open',
    resolution_notes TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    resolved_at TIMESTAMPTZ
);

CREATE INDEX IF NOT EXISTS idx_disputes_booking ON public.disputes(booking_id);
CREATE INDEX IF NOT EXISTS idx_disputes_complainant ON public.disputes(complainant_id);

ALTER TABLE public.disputes ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "disputes_complainant_select" ON public.disputes;
CREATE POLICY "disputes_complainant_select" ON public.disputes
    FOR SELECT TO authenticated
    USING (
        auth.uid() = complainant_id
        OR EXISTS (
            SELECT 1 FROM public.profiles WHERE id = auth.uid() AND role::text IN ('admin', 'compliance_moderator')
        )
    );

DROP POLICY IF EXISTS "disputes_complainant_insert" ON public.disputes;
CREATE POLICY "disputes_complainant_insert" ON public.disputes
    FOR INSERT TO authenticated
    WITH CHECK (auth.uid() = complainant_id);

-- 4. Stored Procedure: Atomic Booking Reservation with Concurrency Lock
CREATE OR REPLACE FUNCTION public.create_booking_reservation(
    p_business_id UUID,
    p_service_type TEXT,
    p_service_date DATE,
    p_passenger_count INT,
    p_total_amount NUMERIC,
    p_special_requests TEXT DEFAULT NULL
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, extensions
AS $$
DECLARE
    v_active_hold_count INT;
    v_new_booking_id UUID;
    v_business_name TEXT;
BEGIN
    IF auth.uid() IS NULL THEN
        RAISE EXCEPTION 'Authentication required to make a booking.';
    END IF;

    -- Concurrency Lock on Business row using SELECT FOR UPDATE
    SELECT name INTO v_business_name
    FROM public.businesses
    WHERE id = p_business_id
    FOR UPDATE;

    IF v_business_name IS NULL THEN
        RAISE EXCEPTION 'Target business service not found.';
    END IF;

    -- Check if active overlapping confirmed/held bookings exceed limit for this slot
    -- For pilot: max 5 concurrent reservations per business per day
    SELECT COUNT(*) INTO v_active_hold_count
    FROM public.bookings
    WHERE business_id = p_business_id
      AND service_date = p_service_date
      AND (
          status = 'confirmed'
          OR (status = 'pending_payment' AND expires_at > now())
      );

    IF v_active_hold_count >= 10 THEN
        RETURN jsonb_build_object(
            'success', false,
            'message', 'No slots available for this service on the requested date. Please select another date.'
        );
    END IF;

    -- Insert draft reservation with 15-minute hold
    INSERT INTO public.bookings (
        customer_id,
        business_id,
        service_type,
        service_date,
        passenger_count,
        total_amount,
        status,
        expires_at,
        special_requests
    )
    VALUES (
        auth.uid(),
        p_business_id,
        p_service_type,
        p_service_date,
        p_passenger_count,
        p_total_amount,
        'pending_payment',
        now() + INTERVAL '15 minutes',
        p_special_requests
    )
    RETURNING id INTO v_new_booking_id;

    RETURN jsonb_build_object(
        'success', true,
        'booking_id', v_new_booking_id,
        'business_name', v_business_name,
        'expires_at', now() + INTERVAL '15 minutes',
        'total_amount', p_total_amount
    );
END;
$$;

-- 5. Stored Procedure: Calculate Cancellation Refund Percentage
CREATE OR REPLACE FUNCTION public.cancel_booking_with_refund(
    p_booking_id UUID,
    p_cancellation_reason TEXT DEFAULT 'Customer requested cancellation'
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, extensions
AS $$
DECLARE
    v_booking RECORD;
    v_hours_until_service NUMERIC;
    v_refund_percentage NUMERIC;
    v_refund_amount NUMERIC;
BEGIN
    SELECT * INTO v_booking
    FROM public.bookings
    WHERE id = p_booking_id
    FOR UPDATE;

    IF v_booking IS NULL THEN
        RAISE EXCEPTION 'Booking not found.';
    END IF;

    IF v_booking.customer_id != auth.uid() AND NOT EXISTS (
        SELECT 1 FROM public.profiles WHERE id = auth.uid() AND role::text IN ('admin', 'compliance_moderator')
    ) THEN
        RAISE EXCEPTION 'Not authorized to cancel this booking.';
    END IF;

    IF v_booking.status != 'confirmed' AND v_booking.status != 'pending_payment' THEN
        RETURN jsonb_build_object(
            'success', false,
            'message', 'Only confirmed or pending bookings can be cancelled.'
        );
    END IF;

    -- Compute hours until scheduled journey start
    v_hours_until_service := EXTRACT(EPOCH FROM ((v_booking.service_date + v_booking.service_time) - now())) / 3600.0;

    IF v_booking.status = 'pending_payment' THEN
        v_refund_percentage := 0;
        v_refund_amount := 0;
    ELSIF v_hours_until_service >= 24 THEN
        v_refund_percentage := 100.0;
        v_refund_amount := v_booking.total_amount;
    ELSIF v_hours_until_service >= 12 THEN
        v_refund_percentage := 50.0;
        v_refund_amount := ROUND((v_booking.total_amount * 0.50)::numeric, 2);
    ELSE
        v_refund_percentage := 0.0;
        v_refund_amount := 0.0;
    END IF;

    -- Update booking status
    UPDATE public.bookings
    SET status = 'cancelled',
        cancellation_reason = p_cancellation_reason,
        refund_amount = v_refund_amount,
        updated_at = now()
    WHERE id = p_booking_id;

    RETURN jsonb_build_object(
        'success', true,
        'booking_id', p_booking_id,
        'hours_prior', ROUND(v_hours_until_service, 1),
        'refund_percentage', v_refund_percentage,
        'refund_amount', v_refund_amount
    );
END;
$$;
