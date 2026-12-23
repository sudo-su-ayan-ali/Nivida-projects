import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
};

interface ReviewPayload {
  requestId: string;
  action: "approve" | "reject";
  reviewNotes?: string;
  rejectionReason?: string;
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

    // Verify caller identity using the caller's JWT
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

    // Trusted admin client for privileged operations
    const adminClient = createClient(supabaseUrl, serviceRoleKey);

    // Verify caller has super_admin role
    const { data: callerProfile, error: profileError } = await adminClient
      .from("users")
      .select("id, roles!inner(name)")
      .eq("id", caller.id)
      .eq("is_active", true)
      .single();

    const callerRole = (callerProfile as { roles?: { name?: string } } | null)
      ?.roles?.name;
    if (profileError || callerRole !== "super_admin") {
      return jsonResponse(
        { error: "Forbidden: Super Admin access required" },
        403,
      );
    }

    const body = (await req.json()) as ReviewPayload;
    if (!body.requestId || !body.action) {
      return jsonResponse({ error: "requestId and action are required" }, 400);
    }

    // Fetch organization request
    const { data: orgReq, error: reqError } = await adminClient
      .from("organization_requests")
      .select("*")
      .eq("id", body.requestId)
      .single();

    if (reqError || !orgReq) {
      return jsonResponse({ error: "Organization request not found" }, 404);
    }

    if (body.action === "reject") {
      if (!body.rejectionReason?.trim()) {
        return jsonResponse({ error: "rejectionReason is required" }, 400);
      }
      if (!["pending", "under_review"].includes(orgReq.status)) {
        return jsonResponse(
          { error: `Cannot reject request in status '${orgReq.status}'` },
          409,
        );
      }

      const { error: rejectError } = await adminClient
        .from("organization_requests")
        .update({
          status: "rejected",
          rejection_reason: body.rejectionReason.trim(),
          review_notes: body.reviewNotes ?? null,
          reviewed_by: caller.id,
          reviewed_at: new Date().toISOString(),
        })
        .eq("id", orgReq.id);

      if (rejectError) {
        return jsonResponse({ error: rejectError.message }, 500);
      }

      return jsonResponse({ status: "rejected", requestId: orgReq.id }, 200);
    }

    // Idempotent approval & provisioning
    if (orgReq.status === "provisioned" && orgReq.tenant_id) {
      return jsonResponse(
        {
          status: "provisioned",
          requestId: orgReq.id,
          tenantId: orgReq.tenant_id,
          idempotent: true,
        },
        200,
      );
    }

    if (!["pending", "under_review", "approved", "failed"].includes(orgReq.status)) {
      return jsonResponse(
        { error: `Cannot approve request in status '${orgReq.status}'` },
        409,
      );
    }

    // Mark approved -> provisioning
    await adminClient
      .from("organization_requests")
      .update({
        status: "provisioning",
        review_notes: body.reviewNotes ?? orgReq.review_notes,
        reviewed_by: caller.id,
        reviewed_at: new Date().toISOString(),
      })
      .eq("id", orgReq.id);

    try {
      // 1. Idempotently create or reuse tenant
      let tenantId: string | null = orgReq.tenant_id;
      if (!tenantId) {
        const { data: existingTenant } = await adminClient
          .from("tenants")
          .select("id")
          .ilike("official_email", orgReq.organization_email)
          .maybeSingle();

        if (existingTenant) {
          tenantId = existingTenant.id;
        } else {
          const { data: newTenant, error: tenantError } = await adminClient
            .from("tenants")
            .insert({
              name: orgReq.organization_name,
              organization_type: orgReq.organization_type,
              official_email: orgReq.organization_email,
              contact_number: orgReq.contact_number,
              address: orgReq.address,
            })
            .select("id")
            .single();

          if (tenantError || !newTenant) {
            throw new Error(tenantError?.message ?? "Failed to create tenant");
          }
          tenantId = newTenant.id;
        }
      }

      // 2. Retrieve master_admin role
      const { data: masterRole, error: roleError } = await adminClient
        .from("roles")
        .select("id")
        .eq("name", "master_admin")
        .single();

      if (roleError || !masterRole) {
        throw new Error("master_admin role not found");
      }

      // 3. Invite Master Admin via Supabase Auth (sends time-limited setup link)
      const { data: inviteData, error: inviteError } =
        await adminClient.auth.admin.inviteUserByEmail(orgReq.applicant_email, {
          data: {
            full_name: orgReq.applicant_name,
            designation: orgReq.designation,
            tenant_id: tenantId,
          },
        });

      let authUserId = inviteData?.user?.id;
      if (inviteError) {
        // Check if auth user already exists (idempotency on retry)
        const { data: existingUsers } = await adminClient.auth.admin.listUsers();
        const found = existingUsers?.users?.find(
          (u) => u.email?.toLowerCase() === orgReq.applicant_email.toLowerCase(),
        );
        if (!found) {
          throw new Error(inviteError.message);
        }
        authUserId = found.id;
      }

      // 4. Upsert public.users profile
      const { error: userUpsertError } = await adminClient
        .from("users")
        .upsert(
          {
            id: authUserId,
            tenant_id: tenantId,
            role_id: masterRole.id,
            full_name: orgReq.applicant_name,
            email: orgReq.applicant_email,
            designation: orgReq.designation,
            is_active: true,
          },
          { onConflict: "id" },
        );

      if (userUpsertError) {
        throw new Error(userUpsertError.message);
      }

      // 5. Mark organization_request as provisioned
      await adminClient
        .from("organization_requests")
        .update({
          status: "provisioned",
          tenant_id: tenantId,
        })
        .eq("id", orgReq.id);

      return jsonResponse(
        {
          status: "provisioned",
          requestId: orgReq.id,
          tenantId,
          masterAdminUserId: authUserId,
        },
        200,
      );
    } catch (provErr) {
      await adminClient
        .from("organization_requests")
        .update({
          status: "failed",
          review_notes: `Provisioning failed: ${(provErr as Error).message}`,
        })
        .eq("id", orgReq.id);

      return jsonResponse({ error: (provErr as Error).message }, 500);
    }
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
