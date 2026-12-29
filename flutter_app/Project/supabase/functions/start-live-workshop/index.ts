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

    const roleName =
      (profile as { roles?: { name?: string } } | null)?.roles?.name ??
      (user.app_metadata?.user_role as string | undefined);

    if (
      !roleName ||
      !["teacher", "admin", "master_admin", "super_admin"].includes(roleName)
    ) {
      return jsonResponse(
        { error: "Forbidden: only instructors/admins can manage live workshops" },
        403,
      );
    }

    const { title, duration, course_code, price_inr, action } = await req.json();
    if (!title || typeof title !== "string") {
      return jsonResponse({ error: "title is required" }, 400);
    }

    const tenantId =
      profile?.tenant_id ??
      (user.app_metadata?.tenant_id as string | undefined) ??
      "a9e8454f-ac6d-485b-9957-96edb0d2cfd4";

    const isEnding = action === "end";
    const nextStatus = isEnding ? "completed" : "live";

    const { data: existing } = await adminClient
      .from("live_workshops")
      .select("id, meeting_url")
      .eq("tenant_id", tenantId)
      .eq("title", title.trim())
      .maybeSingle();

    const roomToken = crypto.randomUUID();
    const payload = {
      tenant_id: tenantId,
      title: title.trim(),
      course_code: course_code ?? "c1",
      price_inr: typeof price_inr === "number" ? price_inr : 1999,
      status: nextStatus,
      description: isEnding
        ? `Completed • ${duration ?? "60 min"}`
        : `LIVE NOW • ${duration ?? "60 min"}`,
      host_id: user.id,
      meeting_url: isEnding
        ? null
        : (existing?.meeting_url ?? `https://vrlearners.live/room/${roomToken}`),
      scheduled_at: new Date().toISOString(),
    };

    let workshopId = existing?.id as string | undefined;
    if (workshopId) {
      const { error: updateErr } = await adminClient
        .from("live_workshops")
        .update(payload)
        .eq("id", workshopId);
      if (updateErr) return jsonResponse({ error: updateErr.message }, 500);
    } else {
      const { data: inserted, error: insertErr } = await adminClient
        .from("live_workshops")
        .insert(payload)
        .select("id")
        .single();
      if (insertErr) return jsonResponse({ error: insertErr.message }, 500);
      workshopId = inserted.id;
    }

    // Notify all students in the tenant (and any unassigned students) when live starts
    let notifiedCount = 0;
    if (!isEnding) {
      const { data: students } = await adminClient
        .from("users")
        .select("id, tenant_id, roles!inner(name)")
        .eq("roles.name", "student")
        .or(`tenant_id.eq.${tenantId},tenant_id.is.null`);

      if (students && students.length > 0) {
        const notificationsPayload = students.map((s) => ({
          tenant_id: s.tenant_id ?? tenantId,
          user_id: s.id,
          title: `Live Class Started: ${title.trim()}`,
          body: `Your instructor just started "${title.trim()}". Complete payment or join now from Upcoming Sessions.`,
          is_read: false,
        }));
        const { error: notifErr } = await adminClient
          .from("notifications")
          .insert(notificationsPayload);
        if (!notifErr) {
          notifiedCount = notificationsPayload.length;
        }
      }
    }

    return jsonResponse({
      ok: true,
      workshop_id: workshopId,
      status: nextStatus,
      notified_students: notifiedCount,
    });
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
