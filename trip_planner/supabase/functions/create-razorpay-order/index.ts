// Supabase Edge Function: create-razorpay-order
// Supports live Razorpay Test/Prod API (when RAZORPAY_KEY_ID & RAZORPAY_KEY_SECRET are set)
// and deterministic sandbox test order generation when testing without merchant keys.

import { serve } from "https://deno.land/std@0.168.0/http/server.ts";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
};

serve(async (req: Request) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  try {
    const body = await req.json();
    const bookingId = String(body?.booking_id ?? "").trim();
    const amountInr = Number(body?.amount_inr ?? 0);
    const purpose = String(body?.purpose ?? "booking").trim();
    const userId = body?.user_id ? String(body.user_id) : undefined;

    if (!bookingId || !Number.isFinite(amountInr) || amountInr <= 0) {
      return new Response(
        JSON.stringify({
          error: "Missing or invalid required fields: booking_id and amount_inr",
        }),
        {
          status: 400,
          headers: { ...corsHeaders, "Content-Type": "application/json" },
        },
      );
    }

    const amountInPaise = Math.round(amountInr * 100);
    const keyId = Deno.env.get("RAZORPAY_KEY_ID")?.trim();
    const keySecret = Deno.env.get("RAZORPAY_KEY_SECRET")?.trim();

    if (keyId && keySecret) {
      const auth = btoa(`${keyId}:${keySecret}`);
      const rzpRes = await fetch("https://api.razorpay.com/v1/orders", {
        method: "POST",
        headers: {
          Authorization: `Basic ${auth}`,
          "Content-Type": "application/json",
        },
        body: JSON.stringify({
          amount: amountInPaise,
          currency: "INR",
          receipt: bookingId.slice(0, 40),
          notes: {
            booking_id: bookingId,
            purpose,
            ...(userId ? { user_id: userId } : {}),
          },
        }),
      });

      const rzpJson = await rzpRes.json();
      if (!rzpRes.ok) {
        return new Response(
          JSON.stringify({
            error: rzpJson?.error?.description ?? "Razorpay order creation failed",
            details: rzpJson,
          }),
          {
            status: rzpRes.status,
            headers: { ...corsHeaders, "Content-Type": "application/json" },
          },
        );
      }

      return new Response(
        JSON.stringify({
          success: true,
          mode: keyId.startsWith("rzp_live_") ? "razorpay_live" : "razorpay_test",
          order_id: rzpJson.id,
          amount_paise: rzpJson.amount,
          currency: rzpJson.currency,
          booking_id: bookingId,
          key_id: keyId,
        }),
        {
          status: 200,
          headers: { ...corsHeaders, "Content-Type": "application/json" },
        },
      );
    }

    const sandboxOrderId = `order_test_${bookingId.replace(/[^a-zA-Z0-9]/g, "").slice(0, 12)}_${Date.now()}`;
    return new Response(
      JSON.stringify({
        success: true,
        mode: "sandbox_test",
        order_id: sandboxOrderId,
        amount_paise: amountInPaise,
        currency: "INR",
        booking_id: bookingId,
        key_id: "rzp_test_BHARAT_YATRA_PILOT",
      }),
      {
        status: 200,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      },
    );
  } catch (error) {
    return new Response(
      JSON.stringify({
        error: error instanceof Error ? error.message : String(error),
      }),
      {
        status: 500,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      },
    );
  }
});
