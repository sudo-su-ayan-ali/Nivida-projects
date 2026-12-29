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
      return jsonResponse(
        { allowed: false, error: "Authentication required to join live workshop" },
        401,
      );
    }

    const callerClient = createClient(supabaseUrl, anonKey, {
      global: { headers: { Authorization: authHeader } },
    });
    const {
      data: { user },
      error: authError,
    } = await callerClient.auth.getUser();
    if (authError || !user) {
      return jsonResponse({ allowed: false, error: "Unauthorized" }, 401);
    }

    const { workshop_id, title, course_code } = await req.json();
    const adminClient = createClient(supabaseUrl, serviceRoleKey);

    // Resolve workshop from DB
    let workshopQuery = adminClient
      .from("live_workshops")
      .select("id, title, status, course_code, meeting_url, tenant_id, price_inr");

    if (workshop_id) {
      workshopQuery = workshopQuery.eq("id", workshop_id);
    } else if (title) {
      workshopQuery = workshopQuery.eq("title", title);
    } else {
      return jsonResponse(
        { allowed: false, error: "workshop_id or title is required" },
        400,
      );
    }

    const { data: workshop, error: wsErr } = await workshopQuery
      .order("scheduled_at", { ascending: false })
      .limit(1)
      .maybeSingle();

    if (wsErr || !workshop) {
      return jsonResponse(
        { allowed: false, error: "Live workshop not found" },
        404,
      );
    }

    if (workshop.status !== "live") {
      return jsonResponse(
        {
          allowed: false,
          error: "This workshop is not currently live.",
          status: workshop.status,
        },
        400,
      );
    }

    // Check caller role — staff hosts can enter their tenant's workshop;
    // all students MUST have a verified payment in `public.verified_payments`.
    const { data: userProfile } = await adminClient
      .from("users")
      .select("roles(name)")
      .eq("id", user.id)
      .maybeSingle();

    const roleName =
      (userProfile as { roles?: { name?: string } } | null)?.roles?.name ??
      (user.app_metadata?.user_role as string | undefined) ??
      "student";

    const isStaff = ["teacher", "admin", "master_admin", "super_admin"].includes(
      roleName,
    );

    if (!isStaff) {
      const targetCourseCode = workshop.course_code ?? course_code ?? "c1";
      const { data: verifiedPayment } = await adminClient
        .from("verified_payments")
        .select("id, razorpay_payment_id, created_at")
        .eq("user_id", user.id)
        .eq("status", "verified")
        .or(`course_code.eq.${targetCourseCode},workshop_id.eq.${workshop.id}`)
        .limit(1)
        .maybeSingle();

      if (!verifiedPayment) {
        return jsonResponse(
          {
            allowed: false,
            payment_required: true,
            course_code: targetCourseCode,
            price_inr: workshop.price_inr ?? 1999,
            error: "Payment required: complete payment to join this live workshop.",
          },
          403,
        );
      }
    }

    return jsonResponse({
      allowed: true,
      workshop_id: workshop.id,
      title: workshop.title,
      course_code: workshop.course_code,
      meeting_url: workshop.meeting_url,
    });
  } catch (err) {
    return jsonResponse({ allowed: false, error: String(err) }, 500);
  }
});

function jsonResponse(payload: unknown, status = 200) {
  return new Response(JSON.stringify(payload), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}
