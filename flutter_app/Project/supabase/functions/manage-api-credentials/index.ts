import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
};

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  try {
    const supabaseUrl = Deno.env.get("SUPABASE_URL")!;
    const anonKey = Deno.env.get("SUPABASE_ANON_KEY")!;
    const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;

    const authHeader = req.headers.get("Authorization");
    if (!authHeader) {
      return jsonResponse({ error: "Missing Authorization header" }, 401);
    }

    const callerClient = createClient(supabaseUrl, anonKey, {
      global: { headers: { Authorization: authHeader } },
    });
    const {
      data: { user },
      error: authError,
    } = await callerClient.auth.getUser();
    if (authError || !user) {
      return jsonResponse({ error: "Unauthorized" }, 401);
    }

    const adminClient = createClient(supabaseUrl, serviceRoleKey);
    const { data: profile } = await adminClient
      .from("users")
      .select("tenant_id, roles(name)")
      .eq("id", user.id)
      .single();

    const roleName = (profile as { roles?: { name?: string } } | null)?.roles?.name;
    if (roleName !== "super_admin" && roleName !== "master_admin") {
      return jsonResponse({ error: "Forbidden: admin role required" }, 403);
    }

    const { provider, secret, public_key, tenant_id } = await req.json();
    if (!provider || !secret) {
      return jsonResponse({ error: "provider and secret are required" }, 400);
    }

    const targetTenantId =
      roleName === "super_admin" ? (tenant_id ?? null) : profile?.tenant_id;

    const encryptionKey = Deno.env.get("CREDENTIAL_ENCRYPTION_KEY") ?? "";
    const { data: credentialId, error } = await adminClient
      .schema("private")
      .rpc("upsert_api_credential", {
        p_provider: provider,
        p_secret: secret,
        p_public_key: public_key ?? null,
        p_tenant_id: targetTenantId ?? null,
        p_encryption_key: encryptionKey,
      });

    if (error) {
      return jsonResponse({ error: error.message }, 500);
    }

    return jsonResponse({ saved: true, id: credentialId, provider });
  } catch (err) {
    return jsonResponse({ error: String(err) }, 500);
  }
});

function jsonResponse(payload: unknown, status = 200) {
  return new Response(JSON.stringify(payload), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}
