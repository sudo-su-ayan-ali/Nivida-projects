-- Add missing `circuit` column to `public.destinations`
-- Fixes PostgrestException 42703: column destinations.circuit does not exist
-- when admin_repository.dart queries/inserts `circuit`.

ALTER TABLE public.destinations
  ADD COLUMN IF NOT EXISTS circuit TEXT;

CREATE INDEX IF NOT EXISTS idx_destinations_circuit
  ON public.destinations (circuit)
  WHERE circuit IS NOT NULL;
