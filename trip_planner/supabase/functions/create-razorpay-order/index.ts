// Supabase Edge Function: create-razorpay-order
// Creates a Razorpay order in paise with booking ID metadata for UPI/Card checkout

import { serve } from "https://deno.land/std@0.168.0/http/server.ts";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};

serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  try {
    const { booking_id, amount_inr, customer_email, customer_phone } = await req.json();

    if (!booking_id || !amount_inr) {
      return new Response(
        JSON.stringify({ error: "Missing required fields: booking_id and amount_inr" }),
        { status: 400, headers: { ...corsHeaders, "Content-Type": "application/json" } }
      );
    }

    const amountInPaise = Math.round(amount_inr * 100);

    // Mock / Simulated Razorpay Order ID for sandbox execution
    const mockOrderId = `order_${booking_id.replace(/-/g, "").substring(0, 14)}_${Date.now()}`;

    return new Response(
      JSON.stringify({
        success: true,
        order_id: mockOrderId,
        amount_paise: amountInPaise,
        currency: "INR",
        booking_id: booking_id,
        key_id: "rzp_test_BHARAT_YATRA_PILOT",
      }),
      { status: 200, headers: { ...corsHeaders, "Content-Type": "application/json" } }
    );
  } catch (error) {
    return new Response(
      JSON.stringify({ error: error.message }),
      { status: 500, headers: { ...corsHeaders, "Content-Type": "application/json" } }
    );
  }
});
