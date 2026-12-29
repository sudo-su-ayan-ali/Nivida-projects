import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
import { resolveApiCredential } from "../_shared/credentials.ts";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
};

interface AnimationRequest {
  prompt: string;
  courseCode?: string;
  courseTitle?: string;
  category?: string;
}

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
      data: { user: caller },
      error: callerError,
    } = await callerClient.auth.getUser();

    if (callerError || !caller) {
      return jsonResponse({ error: "Unauthorized" }, 401);
    }

    const adminClient = createClient(supabaseUrl, serviceRoleKey);
    const { data: profile } = await adminClient
      .from("users")
      .select("tenant_id, roles(name)")
      .eq("id", caller.id)
      .maybeSingle();

    const roleName =
      (profile as { roles?: { name?: string } } | null)?.roles?.name ??
      (caller.app_metadata?.user_role as string | undefined);

    if (
      !roleName ||
      !["teacher", "admin", "master_admin", "super_admin"].includes(roleName)
    ) {
      return jsonResponse(
        { error: "Forbidden: only instructors/admins can generate 3D models" },
        403,
      );
    }

    const body = (await req.json()) as AnimationRequest;
    const userPrompt = body.prompt?.trim();
    if (!userPrompt) {
      return jsonResponse({ error: "prompt is required" }, 400);
    }

    const tenantId =
      profile?.tenant_id ??
      (caller.app_metadata?.tenant_id as string | undefined) ??
      null;

    const geminiCred = await resolveApiCredential(
      adminClient,
      "gemini",
      tenantId,
      "GEMINI_API_KEY",
    );
    const geminiApiKey = geminiCred?.secret;
    if (!geminiApiKey) {
      return jsonResponse(
        { error: "GEMINI_API_KEY not configured in vault or env" },
        500,
      );
    }

    const systemPrompt = `You are an educational 3D simulation designer for VRLearners.
Generate an interactive 3D model JSON specification for the topic requested by the instructor:
Topic/Prompt: "${userPrompt}"
Course: "${body.courseTitle ?? "Science"}" (${body.category ?? "General"})

Return ONLY a valid JSON object (no markdown fences) with this exact schema:
{
  "title": string,
  "topic": string,
  "summary": string,
  "preset": "electromagnetic_induction" | "electromagnetism" | "mechanics" | "atomic" | "custom_3d",
  "primaryParamLabel": string,
  "primaryParamMin": number,
  "primaryParamMax": number,
  "primaryParamDefault": number,
  "secondaryParamLabel": string,
  "secondaryParamMin": number,
  "secondaryParamMax": number,
  "secondaryParamDefault": number,
  "formula": string,
  "objects": [
    {
      "id": string,
      "kind": "coil" | "magnet" | "sphere" | "box" | "cylinder" | "ring" | "arrow" | "field_lines" | "particle_flow",
      "label": string,
      "x": number,
      "y": number,
      "z": number,
      "scale": number,
      "color": "#RRGGBB",
      "motion": "static" | "oscillate_x" | "orbit" | "pulse" | "flow"
    }
  ],
  "steps": [
    {
      "stepNumber": number,
      "title": string,
      "description": string,
      "highlightId": string,
      "primaryParamValue": number,
      "secondaryParamValue": number
    }
  ]
}
Keep coordinates in range [-1.8, 1.8]. Include 4 to 7 objects and 4 clear educational steps.`;

    const llmRes = await fetch(
      "https://generativelanguage.googleapis.com/v1beta/interactions",
      {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          "x-goog-api-key": geminiApiKey,
        },
        body: JSON.stringify({
          model: "gemini-4-hydrogen",
          input: systemPrompt,
        }),
      },
    );

    if (!llmRes.ok) {
      const errText = await llmRes.text();
      return jsonResponse({ error: `LLM error: ${errText}` }, 502);
    }

    const llmData = await llmRes.json();
    const rawText = JSON.stringify(llmData);
    const jsonMatch = rawText.match(/\{[\s\S]*\}/);
    if (!jsonMatch) {
      return jsonResponse({ error: "Failed to parse LLM 3D scene JSON" }, 502);
    }

    const parsed = JSON.parse(jsonMatch[0]) as Record<string, unknown>;
    if (
      !parsed.title ||
      !Array.isArray(parsed.objects) ||
      !Array.isArray(parsed.steps)
    ) {
      return jsonResponse({ error: "Invalid 3D scene schema from LLM" }, 502);
    }

    return jsonResponse(
      {
        source: "ai_generated",
        scene: parsed,
      },
      200,
    );
  } catch (err) {
    return jsonResponse({ error: (err as Error).message }, 500);
  }
});

function jsonResponse(body: Record<string, unknown>, status: number): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}
