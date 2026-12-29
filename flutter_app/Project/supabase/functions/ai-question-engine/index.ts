import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
import { resolveApiCredential } from "../_shared/credentials.ts";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
};

interface QuestionRequest {
  lessonId: string;
  checkpointId?: string;
  topic: string;
  count?: number;
  difficulty?: "easy" | "medium" | "hard";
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
    const { data: userProfile } = await adminClient
      .from("users")
      .select("tenant_id")
      .eq("id", caller.id)
      .single();

    if (!userProfile?.tenant_id) {
      return jsonResponse({ error: "User tenant not found" }, 403);
    }

    const body = (await req.json()) as QuestionRequest;
    if (!body.lessonId || !body.topic) {
      return jsonResponse({ error: "lessonId and topic are required" }, 400);
    }

    // 1. Check existing validated questions in DB first
    const { data: existingSets } = await adminClient
      .from("question_sets")
      .select("id")
      .eq("tenant_id", userProfile.tenant_id)
      .eq("lesson_id", body.lessonId);

    if (existingSets && existingSets.length > 0) {
      const setIds = existingSets.map((s) => s.id);
      const { data: existingQuestions } = await adminClient
        .from("questions")
        .select("id, question_type, prompt, difficulty, marks, question_options(id, option_text, sort_order)")
        .in("question_set_id", setIds)
        .eq("is_validated", true);

      if (existingQuestions && existingQuestions.length > 0) {
        return jsonResponse(
          { source: "database", questions: existingQuestions },
          200,
        );
      }
    }

    // 2. Generate via Gemini API when no suitable questions exist
    const geminiCred = await resolveApiCredential(
      adminClient,
      "gemini",
      userProfile.tenant_id,
      "GEMINI_API_KEY",
    );
    const geminiApiKey = geminiCred?.secret;
    if (!geminiApiKey) {
      return jsonResponse({ error: "GEMINI_API_KEY not configured in vault or env" }, 500);
    }

    const count = body.count ?? 3;
    const difficulty = body.difficulty ?? "medium";
    const prompt = `Generate ${count} ${difficulty} multiple-choice questions for the topic "${body.topic}". Return ONLY valid JSON array with objects: {"prompt": string, "explanation": string, "options": [{"text": string, "is_correct": boolean}]}. Exactly 1 option must have is_correct: true.`;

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
          input: prompt,
        }),
      },
    );

    if (!llmRes.ok) {
      const errText = await llmRes.text();
      return jsonResponse({ error: `LLM error: ${errText}` }, 502);
    }

    const llmData = await llmRes.json();
    const rawText = JSON.stringify(llmData);
    const jsonMatch = rawText.match(/\[[\s\S]*\]/);
    if (!jsonMatch) {
      return jsonResponse({ error: "Failed to parse LLM question JSON" }, 502);
    }

    const generated = JSON.parse(jsonMatch[0]) as Array<{
      prompt: string;
      explanation?: string;
      options: Array<{ text: string; is_correct: boolean }>;
    }>;

    // 3. Validate & store in DB
    const { data: newSet, error: setError } = await adminClient
      .from("question_sets")
      .insert({
        tenant_id: userProfile.tenant_id,
        lesson_id: body.lessonId,
        checkpoint_id: body.checkpointId ?? null,
        title: `AI: ${body.topic}`,
        source: "ai_generated",
      })
      .select("id")
      .single();

    if (setError || !newSet) {
      return jsonResponse({ error: setError?.message ?? "Failed to create set" }, 500);
    }

    const savedQuestions = [];
    for (const q of generated) {
      if (!q.prompt || !Array.isArray(q.options) || q.options.length < 2) {
        continue;
      }

      const { data: savedQ } = await adminClient
        .from("questions")
        .insert({
          tenant_id: userProfile.tenant_id,
          question_set_id: newSet.id,
          question_type: "mcq",
          prompt: q.prompt,
          explanation: q.explanation ?? null,
          difficulty,
          is_validated: true,
        })
        .select("id, question_type, prompt, difficulty, marks")
        .single();

      if (!savedQ) continue;

      const optionRows = q.options.map((o, idx) => ({
        tenant_id: userProfile.tenant_id,
        question_id: savedQ.id,
        option_text: o.text,
        is_correct: Boolean(o.is_correct),
        sort_order: idx,
      }));

      const { data: savedOpts } = await adminClient
        .from("question_options")
        .insert(optionRows)
        .select("id, option_text, sort_order");

      savedQuestions.push({
        ...savedQ,
        question_options: savedOpts ?? [],
      });
    }

    return jsonResponse(
      { source: "ai_generated", questions: savedQuestions },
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
