import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
};

interface ManageCoordinatorPayload {
  action: "create" | "update_password";
  fullName?: string;
  email?: string;
  phone?: string;
  designation?: string;
  salaryAmount?: number;
  coordinatorId?: string;
  password?: string;
  tenantId?: string;
}

function isStrongPassword(password: string): boolean {
  return (
    password.length >= 8 &&
    /[A-Z]/.test(password) &&
    /[a-z]/.test(password) &&
    /[0-9]/.test(password) &&
    /[!@#$%^&*(),.?":{}|<>_\-+=\[\]\\/~`]/.test(password)
  );
}

function initialsForName(name: string): string {
  const parts = name
    .trim()
    .split(/\s+/)
    .filter((p) => p.length > 0);
  if (parts.length >= 2) {
    return `${parts[0][0]}${parts[1][0]}`.toUpperCase();
  }
  const clean = name.trim();
  return clean.slice(0, Math.min(2, clean.length)).toUpperCase() || "CO";
}

function jsonResponse(payload: Record<string, unknown>, status = 200): Response {
  return new Response(JSON.stringify(payload), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}

async function findAuthUserByEmail(
  adminClient: ReturnType<typeof createClient>,
  email: string,
) {
  const target = email.trim().toLowerCase();
  let page = 1;
  while (page <= 10) {
    const { data, error } = await adminClient.auth.admin.listUsers({
      page,
      perPage: 200,
    });
    if (error || !data?.users?.length) return null;
    const match = data.users.find(
      (u) => u.email?.trim().toLowerCase() === target,
    );
    if (match) return match;
    if (data.users.length < 200) return null;
    page += 1;
  }
  return null;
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
    const { data: callerProfile, error: profileError } = await adminClient
      .from("users")
      .select("id, tenant_id, is_active, roles!inner(name)")
      .eq("id", caller.id)
      .eq("is_active", true)
      .single();

    const callerRole = (callerProfile as { roles?: { name?: string } } | null)
      ?.roles?.name;
    if (
      profileError ||
      !callerProfile ||
      (callerRole !== "super_admin" && callerRole !== "master_admin")
    ) {
      return jsonResponse(
        { error: "Forbidden: Master Admin or Super Admin access required" },
        403,
      );
    }

    const body = (await req.json()) as ManageCoordinatorPayload;
    const action = body.action;
    const email = (body.email ?? "").trim().toLowerCase();
    const password = body.password ?? "";
    const fullName = (body.fullName ?? "").trim();

    if (action !== "create" && action !== "update_password") {
      return jsonResponse({ error: "Invalid action" }, 400);
    }
    if (!email || !email.includes("@")) {
      return jsonResponse({ error: "A valid coordinator email is required" }, 400);
    }
    if (!isStrongPassword(password)) {
      return jsonResponse(
        {
          error:
            "Password must be at least 8 characters and include uppercase, lowercase, number, and special character.",
        },
        400,
      );
    }

    const targetTenantId =
      callerRole === "super_admin"
        ? (body.tenantId ?? callerProfile.tenant_id)
        : callerProfile.tenant_id;
    if (!targetTenantId) {
      return jsonResponse(
        { error: "No organization tenant is linked to your account" },
        400,
      );
    }

    const { data: teacherRole, error: roleError } = await adminClient
      .from("roles")
      .select("id")
      .eq("name", "teacher")
      .single();
    if (roleError || !teacherRole) {
      return jsonResponse({ error: "Teacher role not configured" }, 500);
    }

    // Look up existing profile & auth account
    const { data: existingProfile } = await adminClient
      .from("users")
      .select("id, email, full_name, tenant_id, roles!inner(name)")
      .ilike("email", email)
      .maybeSingle();

    const existingRoleName = (
      existingProfile as { roles?: { name?: string } } | null
    )?.roles?.name;

    if (existingProfile) {
      if (existingRoleName !== "teacher") {
        return jsonResponse(
          {
            error:
              "Cannot modify credentials for a non-coordinator account via this tool.",
          },
          403,
        );
      }
      if (
        callerRole !== "super_admin" &&
        existingProfile.tenant_id !== targetTenantId
      ) {
        return jsonResponse(
          { error: "Coordinator belongs to a different organization" },
          403,
        );
      }
    }

    let userId: string | null = existingProfile?.id ?? null;
    const existingAuth = await findAuthUserByEmail(adminClient, email);
    if (!userId && existingAuth) {
      if (callerRole !== "super_admin") {
        // Prevent taking over existing student/external Auth users without a teacher profile.
        const { data: rosterRow } = await adminClient
          .from("coordinator_records")
          .select("id")
          .eq("tenant_id", targetTenantId)
          .ilike("email", email)
          .maybeSingle();
        if (action === "create" || !rosterRow) {
          return jsonResponse(
            {
              error:
                "An account with this email already exists on the platform. Use a different email for this coordinator.",
            },
            409,
          );
        }
      }
      userId = existingAuth.id;
    }

    if (action === "update_password") {
      if (!userId) {
        // Legacy roster-only coordinator: provision auth login with the new password
        const displayName = fullName || email.split("@")[0];
        const { data: created, error: createErr } =
          await adminClient.auth.admin.createUser({
            email,
            password,
            email_confirm: true,
            user_metadata: {
              full_name: displayName,
              designation: body.designation ?? "Coordinator",
              tenant_id: targetTenantId,
            },
          });
        if (createErr || !created.user) {
          return jsonResponse(
            { error: createErr?.message ?? "Failed to create login account" },
            500,
          );
        }
        userId = created.user.id;
        const { error: upsertErr } = await adminClient.from("users").upsert(
          {
            id: userId,
            tenant_id: targetTenantId,
            role_id: teacherRole.id,
            full_name: displayName,
            email,
            designation: body.designation ?? "Coordinator",
            is_active: true,
          },
          { onConflict: "id" },
        );
        if (upsertErr) {
          return jsonResponse({ error: upsertErr.message }, 500);
        }
        return jsonResponse({
          ok: true,
          userId,
          email,
          createdAccount: true,
          message: `Login created and password set for ${email}.`,
        });
      }

      const { error: updateErr } = await adminClient.auth.admin.updateUserById(
        userId,
        {
          password,
          email_confirm: true,
        },
      );
      if (updateErr) {
        return jsonResponse({ error: updateErr.message }, 500);
      }

      // Ensure profile stays linked as teacher in this tenant
      if (!existingProfile) {
        await adminClient.from("users").upsert(
          {
            id: userId,
            tenant_id: targetTenantId,
            role_id: teacherRole.id,
            full_name: fullName || email.split("@")[0],
            email,
            designation: body.designation ?? "Coordinator",
            is_active: true,
          },
          { onConflict: "id" },
        );
      }

      return jsonResponse({
        ok: true,
        userId,
        email,
        createdAccount: false,
        message: `Password updated for ${email}.`,
      });
    }

    // action === "create"
    if (!fullName) {
      return jsonResponse({ error: "Coordinator full name is required" }, 400);
    }

    let createdAccount = false;
    if (userId) {
      const { error: updateErr } = await adminClient.auth.admin.updateUserById(
        userId,
        {
          password,
          email_confirm: true,
          user_metadata: {
            full_name: fullName,
            designation: body.designation ?? "Coordinator",
            tenant_id: targetTenantId,
          },
        },
      );
      if (updateErr) {
        return jsonResponse({ error: updateErr.message }, 500);
      }
    } else {
      const { data: created, error: createErr } =
        await adminClient.auth.admin.createUser({
          email,
          password,
          email_confirm: true,
          user_metadata: {
            full_name: fullName,
            designation: body.designation ?? "Coordinator",
            tenant_id: targetTenantId,
          },
        });
      if (createErr || !created.user) {
        return jsonResponse(
          { error: createErr?.message ?? "Failed to create coordinator account" },
          500,
        );
      }
      userId = created.user.id;
      createdAccount = true;
    }

    const { error: profileUpsertErr } = await adminClient.from("users").upsert(
      {
        id: userId,
        tenant_id: targetTenantId,
        role_id: teacherRole.id,
        full_name: fullName,
        email,
        designation: body.designation ?? "Coordinator",
        is_active: true,
      },
      { onConflict: "id" },
    );
    if (profileUpsertErr) {
      return jsonResponse({ error: profileUpsertErr.message }, 500);
    }

    const { data: existingRoster } = await adminClient
      .from("coordinator_records")
      .select("id")
      .eq("tenant_id", targetTenantId)
      .ilike("email", email)
      .maybeSingle();

    const coordinatorRecordId =
      existingRoster?.id || body.coordinatorId?.trim() || `co-${Date.now()}`;
    await adminClient.from("coordinator_records").upsert({
      id: coordinatorRecordId,
      tenant_id: targetTenantId,
      name: fullName,
      email,
      phone: (body.phone ?? "").trim(),
      avatar: initialsForName(fullName),
      courses_count: 0,
      students_count: 0,
      revenue: 0,
      status: "Active",
      payout_status: "Pending",
      salary_amount: Number.isFinite(body.salaryAmount)
        ? Math.max(0, Math.round(body.salaryAmount!))
        : 75000,
      leaves_taken: 0,
      leaves_total: 12,
      course_names: [],
      joined_on: new Date().toISOString().split("T")[0],
    });

    return jsonResponse({
      ok: true,
      userId,
      email,
      role: "teacher",
      tenantId: targetTenantId,
      createdAccount,
      message: createdAccount
        ? `Created coordinator login for ${email}.`
        : `Updated existing coordinator login and password for ${email}.`,
    });
  } catch (err) {
    return jsonResponse(
      { error: err instanceof Error ? err.message : String(err) },
      500,
    );
  }
});
