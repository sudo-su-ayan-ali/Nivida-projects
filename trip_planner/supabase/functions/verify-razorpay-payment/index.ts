// Supabase Edge Function: verify-razorpay-payment
// Verifies Razorpay checkout signature (order_id|payment_id) for test & live mode.

import { serve } from "https://deno.land/std@0.168.0/http/server.ts";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
};

async function computeHmacHex(secret: string, payload: string): Promise<string> {
  const enc = new TextEncoder();
  const key = await crypto.subtle.importKey(
    "raw",
    enc.encode(secret),
    { name: "HMAC", hash: "SHA-256" },
    false,
    ["sign"],
  );
  const sig = await crypto.subtle.sign("HMAC", key, enc.encode(payload));
  return Array.from(new Uint8Array(sig))
    .map((b) => b.toString(16).padStart(2, "0"))
    .join("");
}

serve(async (req: Request) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  try {
    const body = await req.json();
    const orderId = String(body?.razorpay_order_id ?? "").trim();
    const paymentId = String(body?.razorpay_payment_id ?? "").trim();
    const signature = String(body?.razorpay_signature ?? "").trim();

    if (!orderId || !paymentId) {
      return new Response(
        JSON.stringify({
          verified: false,
          error: "Missing razorpay_order_id or razorpay_payment_id",
        }),
        {
          status: 400,
          headers: { ...corsHeaders, "Content-Type": "application/json" },
        },
      );
    }

    const keySecret = Deno.env.get("RAZORPAY_KEY_SECRET")?.trim();
    if (keySecret) {
      const expected = await computeHmacHex(keySecret, `${orderId}|${paymentId}`);
      if (signature !== expected) {
        return new Response(
          JSON.stringify({ verified: false, error: "Signature mismatch" }),
          {
            status: 400,
            headers: { ...corsHeaders, "Content-Type": "application/json" },
          },
        );
      }
      return new Response(
        JSON.stringify({
          verified: true,
          mode: "razorpay_hmac_verified",
          order_id: orderId,
          payment_id: paymentId,
        }),
        {
          status: 200,
          headers: { ...corsHeaders, "Content-Type": "application/json" },
        },
      );
    }

    // Sandbox test mode when merchant secret is not yet configured
    if (!orderId.startsWith("order_")) {
      return new Response(
        JSON.stringify({ verified: false, error: "Invalid test order ID" }),
        {
          status: 400,
          headers: { ...corsHeaders, "Content-Type": "application/json" },
        },
      );
    }

    return new Response(
      JSON.stringify({
        verified: true,
        mode: "sandbox_test",
        order_id: orderId,
        payment_id: paymentId,
      }),
      {
        status: 200,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      },
    );
  } catch (error) {
    return new Response(
      JSON.stringify({
        verified: false,
        error: error instanceof Error ? error.message : String(error),
      }),
      {
        status: 500,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      },
    );
  }
});
