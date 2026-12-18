// Server-side Gemini Proxy Edge Function
// Keeps GEMINI_API_KEY strictly on the server (Deno env / service_role app_secrets)
// so no API key is ever exposed to Flutter client bundles or network traffic.

import { serve } from "https://deno.land/std@0.168.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
};

async function resolveGeminiKey(): Promise<string | null> {
  const envKey = Deno.env.get("GEMINI_API_KEY");
  if (envKey && envKey.trim().length > 0) {
    return envKey.trim();
  }

  const supabaseUrl = Deno.env.get("SUPABASE_URL");
  const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  if (!supabaseUrl || !serviceRoleKey) return null;

  const adminClient = createClient(supabaseUrl, serviceRoleKey);
  const { data } = await adminClient
    .from("app_secrets")
    .select("value")
    .eq("key", "gemini_api_key")
    .maybeSingle();

  return (data?.value as string | undefined) ?? null;
}

serve(async (req: Request) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  try {
    const geminiApiKey = await resolveGeminiKey();
    if (!geminiApiKey) {
      return new Response(
        JSON.stringify({ error: "GEMINI_API_KEY is not configured on server" }),
        {
          status: 500,
          headers: { ...corsHeaders, "Content-Type": "application/json" },
        },
      );
    }

    const body = await req.json();
    const model =
      typeof body?.model === "string" && body.model.trim().length > 0
        ? body.model.trim()
        : "gemini-3.5-flash-lite";

    const upstreamPayload: Record<string, unknown> = {
      contents: body?.contents ?? [],
    };
    if (body?.systemInstruction) {
      upstreamPayload.systemInstruction = body.systemInstruction;
    }
    if (body?.generationConfig) {
      upstreamPayload.generationConfig = body.generationConfig;
    }

    const upstreamRes = await fetch(
      `https://generativelanguage.googleapis.com/v1beta/models/${model}:generateContent?key=${geminiApiKey}`,
      {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify(upstreamPayload),
      },
    );

    const responseText = await upstreamRes.text();
    return new Response(responseText, {
      status: upstreamRes.status,
      headers: { ...corsHeaders, "Content-Type": "application/json" },
    });
  } catch (err) {
    return new Response(
      JSON.stringify({ error: err instanceof Error ? err.message : String(err) }),
      {
        status: 500,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      },
    );
  }
});
