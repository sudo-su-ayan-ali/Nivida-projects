import { SupabaseClient } from "https://esm.sh/@supabase/supabase-js@2";

export interface ResolvedCredential {
  publicKey: string | null;
  secret: string;
}

/**
 * Resolves an API credential dynamically from `private.api_credentials`
 * (encrypted via pgcrypto), falling back to Deno.env when unseeded.
 */
export async function resolveApiCredential(
  adminClient: SupabaseClient,
  provider: string,
  tenantId?: string | null,
  envSecretName?: string,
): Promise<ResolvedCredential | null> {
  try {
    const encryptionKey = Deno.env.get("CREDENTIAL_ENCRYPTION_KEY") ?? "";
    const { data, error } = await adminClient
      .schema("private")
      .rpc("get_api_credential", {
        p_provider: provider,
        p_tenant_id: tenantId ?? null,
        p_encryption_key: encryptionKey,
      });

    if (!error && Array.isArray(data) && data.length > 0 && data[0]?.secret) {
      return {
        publicKey: data[0].public_key ?? null,
        secret: String(data[0].secret),
      };
    }
  } catch {
    // Fall back to environment variable below if vault is not yet seeded.
  }

  if (envSecretName) {
    const envSecret = Deno.env.get(envSecretName);
    if (envSecret) {
      return { publicKey: null, secret: envSecret };
    }
  }

  return null;
}
