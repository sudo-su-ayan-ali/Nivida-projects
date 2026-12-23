import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
};

interface AnswerSubmission {
  questionId: string;
  selectedOptionIds: string[];
}

interface GradePayload {
  attemptId: string;
  answers: AnswerSubmission[];
  timeTakenSeconds?: number;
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
    const body = (await req.json()) as GradePayload;

    if (!body.attemptId || !Array.isArray(body.answers)) {
      return jsonResponse(
        { error: "attemptId and answers array are required" },
        400,
      );
    }

    // Verify attempt belongs to caller
    const { data: attempt, error: attemptError } = await adminClient
      .from("assessment_attempts")
      .select("id, tenant_id, student_id, assessment_id")
      .eq("id", body.attemptId)
      .single();

    if (attemptError || !attempt || attempt.student_id !== caller.id) {
      return jsonResponse({ error: "Attempt not found or forbidden" }, 403);
    }

    const questionIds = body.answers.map((a) => a.questionId);
    const { data: questions } = await adminClient
      .from("questions")
      .select("id, marks, explanation")
      .in("id", questionIds);

    const { data: options } = await adminClient
      .from("question_options")
      .select("id, question_id, is_correct")
      .in("question_id", questionIds);

    const questionMap = new Map(
      (questions ?? []).map((q) => [q.id as string, q]),
    );
    const correctOptionsMap = new Map<string, Set<string>>();
    for (const opt of options ?? []) {
      if (opt.is_correct) {
        const set = correctOptionsMap.get(opt.question_id) ?? new Set<string>();
        set.add(opt.id);
        correctOptionsMap.set(opt.question_id, set);
      }
    }

    let correctCount = 0;
    let totalMarks = 0;
    let obtainedMarks = 0;
    const answerRows = [];
    const feedback = [];

    for (const ans of body.answers) {
      const q = questionMap.get(ans.questionId);
      const qMarks = Number(q?.marks ?? 1);
      totalMarks += qMarks;

      const expected = correctOptionsMap.get(ans.questionId) ?? new Set<string>();
      const selected = new Set(ans.selectedOptionIds);
      const isCorrect =
        expected.size === selected.size &&
        [...expected].every((id) => selected.has(id));

      if (isCorrect) {
        correctCount++;
        obtainedMarks += qMarks;
      }

      answerRows.push({
        tenant_id: attempt.tenant_id,
        attempt_id: attempt.id,
        question_id: ans.questionId,
        selected_option_ids: ans.selectedOptionIds,
        is_correct: isCorrect,
        marks_awarded: isCorrect ? qMarks : 0,
      });

      feedback.push({
        questionId: ans.questionId,
        isCorrect,
        correctOptionIds: [...expected],
        explanation: q?.explanation ?? null,
      });
    }

    await adminClient.from("student_answers").insert(answerRows);

    const totalQuestions = body.answers.length;
    const incorrectCount = totalQuestions - correctCount;
    const accuracyPercentage =
      totalMarks > 0 ? Number(((obtainedMarks / totalMarks) * 100).toFixed(2)) : 0;

    await adminClient
      .from("assessment_attempts")
      .update({
        submitted_at: new Date().toISOString(),
        time_taken_seconds: body.timeTakenSeconds ?? null,
      })
      .eq("id", attempt.id);

    const { data: scoringResult, error: scoreError } = await adminClient
      .from("scoring_results")
      .upsert(
        {
          tenant_id: attempt.tenant_id,
          attempt_id: attempt.id,
          total_questions: totalQuestions,
          correct_count: correctCount,
          incorrect_count: incorrectCount,
          total_marks: totalMarks,
          obtained_marks: obtainedMarks,
          accuracy_percentage: accuracyPercentage,
          feedback_summary: `Scored ${obtainedMarks}/${totalMarks} (${accuracyPercentage}%)`,
        },
        { onConflict: "attempt_id" },
      )
      .select()
      .single();

    if (scoreError) {
      return jsonResponse({ error: scoreError.message }, 500);
    }

    return jsonResponse(
      {
        scoringResult,
        feedback,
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
