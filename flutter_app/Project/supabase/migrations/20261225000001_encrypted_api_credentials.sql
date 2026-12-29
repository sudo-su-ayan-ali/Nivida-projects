-- Encrypted API Credential Vault & Dynamic Retrieval
-- Keeps all secret API keys encrypted at rest in `private.api_credentials`
-- and exposes only non-secret public keys via `public.get_public_gateway_config`.

CREATE EXTENSION IF NOT EXISTS pgcrypto;

CREATE SCHEMA IF NOT EXISTS private;

CREATE TABLE IF NOT EXISTS private.api_credentials (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  tenant_id uuid REFERENCES public.tenants(id) ON DELETE CASCADE,
  provider text NOT NULL,
  public_key text,
  encrypted_secret bytea NOT NULL,
  is_active boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE UNIQUE INDEX IF NOT EXISTS idx_api_credentials_tenant_provider
  ON private.api_credentials (
    COALESCE(tenant_id, '00000000-0000-0000-0000-000000000000'::uuid),
    provider
  );

-- Lock down `private` schema from all client roles
REVOKE ALL ON SCHEMA private FROM PUBLIC, anon, authenticated;
REVOKE ALL ON ALL TABLES IN SCHEMA private FROM PUBLIC, anon, authenticated;

-- Encrypt and upsert an API credential (service_role only)
CREATE OR REPLACE FUNCTION private.upsert_api_credential(
  p_provider text,
  p_secret text,
  p_public_key text DEFAULT NULL,
  p_tenant_id uuid DEFAULT NULL,
  p_encryption_key text DEFAULT ''
)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = private, public, extensions
AS $$
DECLARE
  v_key text;
  v_id uuid;
BEGIN
  v_key := NULLIF(p_encryption_key, '');
  IF v_key IS NULL THEN
    v_key := COALESCE(
      NULLIF(current_setting('app.settings.credential_key', true), ''),
      'vrlearners-default-vault-key'
    );
  END IF;

  INSERT INTO private.api_credentials (
    tenant_id,
    provider,
    public_key,
    encrypted_secret,
    is_active,
    updated_at
  )
  VALUES (
    p_tenant_id,
    lower(trim(p_provider)),
    NULLIF(trim(p_public_key), ''),
    pgp_sym_encrypt(p_secret, v_key),
    true,
    now()
  )
  ON CONFLICT (
    COALESCE(tenant_id, '00000000-0000-0000-0000-000000000000'::uuid),
    provider
  )
  DO UPDATE SET
    public_key = COALESCE(EXCLUDED.public_key, private.api_credentials.public_key),
    encrypted_secret = EXCLUDED.encrypted_secret,
    is_active = true,
    updated_at = now()
  RETURNING id INTO v_id;

  RETURN v_id;
END;
$$;

-- Decrypt and retrieve an active API credential (service_role only)
CREATE OR REPLACE FUNCTION private.get_api_credential(
  p_provider text,
  p_tenant_id uuid DEFAULT NULL,
  p_encryption_key text DEFAULT ''
)
RETURNS TABLE (
  public_key text,
  secret text
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = private, public, extensions
AS $$
DECLARE
  v_key text;
BEGIN
  v_key := NULLIF(p_encryption_key, '');
  IF v_key IS NULL THEN
    v_key := COALESCE(
      NULLIF(current_setting('app.settings.credential_key', true), ''),
      'vrlearners-default-vault-key'
    );
  END IF;

  RETURN QUERY
  SELECT
    c.public_key,
    pgp_sym_decrypt(c.encrypted_secret, v_key) AS secret
  FROM private.api_credentials c
  WHERE c.provider = lower(trim(p_provider))
    AND c.is_active = true
    AND (c.tenant_id = p_tenant_id OR c.tenant_id IS NULL)
  ORDER BY c.tenant_id NULLS LAST
  LIMIT 1;
END;
$$;

REVOKE ALL ON FUNCTION private.upsert_api_credential(text, text, text, uuid, text)
  FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION private.get_api_credential(text, uuid, text)
  FROM PUBLIC, anon, authenticated;
GRANT USAGE ON SCHEMA private TO service_role;
GRANT EXECUTE ON FUNCTION private.upsert_api_credential(text, text, text, uuid, text)
  TO service_role;
GRANT EXECUTE ON FUNCTION private.get_api_credential(text, uuid, text)
  TO service_role;

-- Safe public RPC returning ONLY non-secret publishable keys (e.g. Razorpay Key ID)
CREATE OR REPLACE FUNCTION public.get_public_gateway_config(
  p_provider text,
  p_tenant_id uuid DEFAULT NULL
)
RETURNS text
LANGUAGE sql
SECURITY DEFINER
STABLE
SET search_path = private, public
AS $$
  SELECT c.public_key
  FROM private.api_credentials c
  WHERE c.provider = lower(trim(p_provider))
    AND c.is_active = true
    AND c.public_key IS NOT NULL
    AND (c.tenant_id = p_tenant_id OR c.tenant_id IS NULL)
  ORDER BY c.tenant_id NULLS LAST
  LIMIT 1;
$$;

GRANT EXECUTE ON FUNCTION public.get_public_gateway_config(text, uuid)
  TO anon, authenticated;
