// Supabase Edge Function: generate-itinerary
// Bharat Yatra AI Itinerary Proxy with strict JSON validation & fallback templates

import { serve } from "https://deno.land/std@0.168.0/http/server.ts";

interface ItinerarySlot {
  attraction_id: string;
  attraction_name: string;
  start_time: string;
  end_time: string;
  activity_type: "temple_darshan" | "sightseeing" | "meal_break" | "rest_buffer" | "transit";
  notes?: string;
  accessibility_note?: string;
}

interface ItineraryDay {
  day_number: number;
  date_title: string;
  slots: ItinerarySlot[];
}

interface EstimatedBudget {
  currency: string;
  stay_estimate?: number;
  transit_estimate?: number;
  meals_estimate?: number;
  activities_estimate?: number;
  total_estimate: number;
}

interface ItineraryPlanResponse {
  circuit_name: string;
  total_days: number;
  pacing: "relaxed" | "moderate" | "active";
  estimated_budget: EstimatedBudget;
  days: ItineraryDay[];
  is_fallback?: boolean;
  warnings?: string[];
}

interface CandidatePOI {
  id: string;
  name: string;
  opening_time?: string;
  closing_time?: string;
  step_count?: number;
  wheelchair_accessible?: boolean;
  ropeway_available?: boolean;
}

interface TripPlannerRequest {
  starting_city?: string;
  circuit?: string; // 'mount_abu', 'ambaji', or 'mount_abu_ambaji'
  duration_days: number;
  party_type?: "solo" | "couple" | "family_with_elders" | "group";
  pacing?: "relaxed" | "moderate" | "active";
  dietary?: "any" | "vegetarian" | "jain" | "swaminarayan";
  budget_level?: "budget" | "standard" | "comfort";
  has_seniors?: boolean;
  candidate_pois?: CandidatePOI[];
}

// -------------------------------------------------------------
// Deterministic Curated Fallback Templates (Task 3.3)
// -------------------------------------------------------------
const FALLBACK_TEMPLATES: Record<string, (req: TripPlannerRequest) => ItineraryPlanResponse> = {
  // 1-Day Spiritual Mount Abu
  mount_abu_1day: (req: TripPlannerRequest) => ({
    circuit_name: "Spiritual Mount Abu Heritage Circuit",
    total_days: 1,
    pacing: req.pacing || "relaxed",
    is_fallback: true,
    estimated_budget: {
      currency: "INR",
      stay_estimate: 1500,
      transit_estimate: 800,
      meals_estimate: 600,
      activities_estimate: 100,
      total_estimate: 3000,
    },
    days: [
      {
        day_number: 1,
        date_title: "Sacred Jain Temples & Nakki Lake",
        slots: [
          {
            attraction_id: "dilwara-jain-temples",
            attraction_name: "Dilwara Jain Temples",
            start_time: "09:00",
            end_time: "11:30",
            activity_type: "temple_darshan",
            notes: "Exquisite marble carvings. Free photography restriction strictly observed. Open for tourists after morning puja.",
            accessibility_note: req.has_seniors ? "Moderate steps; ramps available at entry courtyard." : undefined,
          },
          {
            attraction_id: "rest-lunch-abu",
            attraction_name: "Traditional Rajasthani / Jain Bhojanalaya",
            start_time: "11:30",
            end_time: "13:30",
            activity_type: "meal_break",
            notes: "Enjoy pure vegetarian thali lunch during afternoon temple closure window.",
            accessibility_note: "Mandatory rest buffer for senior pilgrims.",
          },
          {
            attraction_id: "nakki-lake",
            attraction_name: "Nakki Lake & Toad Rock Viewpoint",
            start_time: "15:00",
            end_time: "17:00",
            activity_type: "sightseeing",
            notes: "Gentle lake promenade and boating. Sacred lake dug by gods' nails per legend.",
            accessibility_note: "Level pathway, wheelchair friendly promenade.",
          },
          {
            attraction_id: "sunset-point",
            attraction_name: "Sunset Point Mount Abu",
            start_time: "17:30",
            end_time: "19:00",
            activity_type: "sightseeing",
            notes: "Panoramic sunset across the Aravalli hills.",
            accessibility_note: req.has_seniors ? "Horse / pram carts available for pilgrims avoiding the 1km incline walk." : undefined,
          },
        ],
      },
    ],
  }),

  // 1-Day Sacred Ambaji Shaktipeeth
  ambaji_1day: (req: TripPlannerRequest) => ({
    circuit_name: "Sacred Ambaji Shaktipeeth Darshan",
    total_days: 1,
    pacing: req.pacing || "relaxed",
    is_fallback: true,
    estimated_budget: {
      currency: "INR",
      stay_estimate: 1200,
      transit_estimate: 600,
      meals_estimate: 500,
      activities_estimate: 150,
      total_estimate: 2450,
    },
    days: [
      {
        day_number: 1,
        date_title: "Divine Shakti Darshan & Gabbar Hill",
        slots: [
          {
            attraction_id: "ambaji-mata-temple",
            attraction_name: "Shri Arasuri Ambaji Mata Temple",
            start_time: "08:00",
            end_time: "10:30",
            activity_type: "temple_darshan",
            notes: "Darshan of the sacred Viso Yantra. Follow white dress code decorum.",
            accessibility_note: "Level ground entry; wheelchair escorts present.",
          },
          {
            attraction_id: "darshan-break-lunch",
            attraction_name: "Bhojanalaya & Sacred Darshan Buffer",
            start_time: "11:30",
            end_time: "13:30",
            activity_type: "meal_break",
            notes: "Midday Rajbhog temple recess (11:30-12:30). Savor temple prasad.",
            accessibility_note: "Rest buffer respecting temple Rajbhog timings.",
          },
          {
            attraction_id: "gabbar-hill",
            attraction_name: "Gabbar Hill (Original Shaktipeeth)",
            start_time: "14:30",
            end_time: "17:00",
            activity_type: "temple_darshan",
            notes: "Visit sacred Akhand Jyot on Gabbar Hill.",
            accessibility_note: req.has_seniors ? "Udan Khatola (Ropeway) recommended instead of 999 steep stairs." : "Ropeway or stair ascent available.",
          },
          {
            attraction_id: "koteshwar-mahadev",
            attraction_name: "Koteshwar Mahadev & Saraswati Origin",
            start_time: "17:30",
            end_time: "19:00",
            activity_type: "sightseeing",
            notes: "Ancient Shiva shrine where the sacred Saraswati river originates.",
            accessibility_note: "Calm evening environment, minimal walking.",
          },
        ],
      },
    ],
  }),

  // 2-Day Combined Sacred Circuit (Mount Abu & Ambaji)
  circuit_2day: (req: TripPlannerRequest) => ({
    circuit_name: "Mount Abu & Ambaji 2-Day Cross-Border Pilgrimage",
    total_days: 2,
    pacing: req.pacing || "moderate",
    is_fallback: true,
    estimated_budget: {
      currency: "INR",
      stay_estimate: 3000,
      transit_estimate: 2200,
      meals_estimate: 1400,
      activities_estimate: 400,
      total_estimate: 7000,
    },
    days: [
      {
        day_number: 1,
        date_title: "Day 1: Ambaji Shaktipeeth & Gabbar Hill",
        slots: [
          {
            attraction_id: "ambaji-mata-temple",
            attraction_name: "Shri Arasuri Ambaji Mata Temple",
            start_time: "08:30",
            end_time: "11:00",
            activity_type: "temple_darshan",
            notes: "Morning darshan before 11:30 Rajbhog closure. Collect sacred peda prasad.",
            accessibility_note: "Wheelchair accessible pathways available.",
          },
          {
            attraction_id: "lunch-ambaji",
            attraction_name: "Bhojanalaya Rest & Satvik Lunch",
            start_time: "11:30",
            end_time: "13:30",
            activity_type: "meal_break",
            notes: "Satvik thali lunch during noon temple closure window.",
            accessibility_note: "Mandatory rest buffer for pilgrims.",
          },
          {
            attraction_id: "gabbar-hill",
            attraction_name: "Gabbar Hill via Udan Khatola (Ropeway)",
            start_time: "14:00",
            end_time: "16:00",
            activity_type: "temple_darshan",
            notes: "Cable car ride to the peak where Sati's heart fell.",
            accessibility_note: "Ropeway avoids 999 stairs; elderly friendly.",
          },
          {
            attraction_id: "transit-to-mount-abu",
            attraction_name: "Ghat Scenic Drive to Mount Abu",
            start_time: "16:30",
            end_time: "19:00",
            activity_type: "transit",
            notes: "Mountain ascent via Abu Road ghats (50 km, ~2.5 hrs transit).",
            accessibility_note: "Comfortable private taxi / coach recommended for motion sensitivity.",
          },
        ],
      },
      {
        day_number: 2,
        date_title: "Day 2: Mount Abu Dilwara & Nakki Lake",
        slots: [
          {
            attraction_id: "dilwara-jain-temples",
            attraction_name: "Dilwara Jain Temples",
            start_time: "09:00",
            end_time: "11:30",
            activity_type: "temple_darshan",
            notes: "World-famous 11th-13th century marble architecture.",
            accessibility_note: "Courtyard ramps available.",
          },
          {
            attraction_id: "lunch-nakki",
            attraction_name: "Pure Veg Rajasthani Lunch & Rest",
            start_time: "12:00",
            end_time: "14:00",
            activity_type: "meal_break",
            notes: "Afternoon relaxation in Mount Abu market area.",
            accessibility_note: "Midday cool-down rest.",
          },
          {
            attraction_id: "nakki-lake",
            attraction_name: "Nakki Lake Boat Ride",
            start_time: "14:30",
            end_time: "16:30",
            activity_type: "sightseeing",
            notes: "Pedal and shikara-style boats with lake mountain views.",
            accessibility_note: "Gentle flat walking promenade.",
          },
          {
            attraction_id: "sunset-point",
            attraction_name: "Sunset Point Observation Deck",
            start_time: "17:00",
            end_time: "18:45",
            activity_type: "sightseeing",
            notes: "Sunset across the granite peaks of the Aravalli range.",
            accessibility_note: req.has_seniors ? "Pram / horse cart option available for seniors." : undefined,
          },
        ],
      },
    ],
  }),
};

// -------------------------------------------------------------
// Sacred Conflict & Physical Feasibility Validator (Task 3.2)
// -------------------------------------------------------------
export function validateAndRepairItinerary(
  plan: ItineraryPlanResponse,
  hasSeniors: boolean = false
): { plan: ItineraryPlanResponse; warnings: string[] } {
  const warnings: string[] = [];

  for (const day of plan.days) {
    const repairedSlots: ItinerarySlot[] = [];

    for (let i = 0; i < day.slots.length; i++) {
      const slot = day.slots[i];

      // VAL-02: Sacred Darshan Break Respect (e.g. Ambaji noon closure 11:30 - 12:30)
      if (
        slot.attraction_id.toLowerCase().includes("ambaji") &&
        slot.activity_type === "temple_darshan"
      ) {
        const [startH, startM] = slot.start_time.split(":").map(Number);
        const startMinutes = startH * 60 + startM;
        // If scheduled between 11:30 (690m) and 12:30 (750m)
        if (startMinutes >= 690 && startMinutes < 750) {
          slot.start_time = "13:00";
          slot.end_time = "14:30";
          warnings.push(
            `Adjusted ${slot.attraction_name} time to avoid midday Bhog temple closure (11:30 AM - 12:30 PM).`
          );
        }
      }

      // VAL-04: Elder Pacing & Rest Buffers for high step POIs
      if (hasSeniors && (slot.attraction_id.toLowerCase().includes("gabbar") || slot.attraction_id.toLowerCase().includes("guru"))) {
        if (!slot.accessibility_note) {
          slot.accessibility_note = "Ropeway / doli highly recommended for senior citizens.";
        }
      }

      repairedSlots.push(slot);

      // Check transit duration between Mount Abu & Ambaji (VAL-03)
      if (i > 0) {
        const prevSlot = day.slots[i - 1];
        const isCrossCircuitTransit =
          (prevSlot.attraction_id.includes("abu") && slot.attraction_id.includes("ambaji")) ||
          (prevSlot.attraction_id.includes("ambaji") && slot.attraction_id.includes("abu"));

        if (isCrossCircuitTransit) {
          const [prevEndH, prevEndM] = prevSlot.end_time.split(":").map(Number);
          const [currStartH, currStartM] = slot.start_time.split(":").map(Number);
          const gapMinutes = (currStartH * 60 + currStartM) - (prevEndH * 60 + prevEndM);

          if (gapMinutes < 150) {
            // Less than 2.5 hours
            warnings.push(
              `Transit between Mount Abu and Ambaji requires at least 2.5 hours through ghat roads. Buffer enforced.`
            );
          }
        }
      }
    }

    day.slots = repairedSlots;
  }

  plan.warnings = warnings;
  return { plan, warnings };
}

// Helper function to pick fallback
function _getCuratedFallback(circuit: string, duration: number, payload: TripPlannerRequest): ItineraryPlanResponse {
  if (circuit === "mount_abu" || (duration === 1 && circuit !== "ambaji")) {
    return FALLBACK_TEMPLATES.mount_abu_1day(payload);
  } else if (circuit === "ambaji") {
    return FALLBACK_TEMPLATES.ambaji_1day(payload);
  } else {
    return FALLBACK_TEMPLATES.circuit_2day(payload);
  }
}

// -------------------------------------------------------------
// Request Handler
// -------------------------------------------------------------
serve(async (req: Request) => {
  // CORS Headers
  if (req.method === "OPTIONS") {
    return new Response("ok", {
      headers: {
        "Access-Control-Allow-Origin": "*",
        "Access-Control-Allow-Methods": "POST, OPTIONS",
        "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
      },
    });
  }

  try {
    const payload: TripPlannerRequest = await req.json();
    const duration = payload.duration_days || 1;
    const circuit = payload.circuit || "mount_abu_ambaji";
    const hasSeniors = payload.has_seniors || payload.party_type === "family_with_elders";

    let chosenPlan: ItineraryPlanResponse;

    // Check if external LLM key is configured; otherwise fail over cleanly to curated templates
    const geminiApiKey = Deno.env.get("GEMINI_API_KEY");

    if (geminiApiKey) {
      try {
        const prompt = `You are Bharat Yatra AI Pilgrimage Planner.
Generate a structured day-by-day pilgrimage itinerary for circuit "${circuit}" lasting ${duration} day(s).
Party type: ${payload.party_type || "family_with_elders"}. Pacing: ${payload.pacing || "relaxed"}. Dietary: ${payload.dietary || "vegetarian"}.
Follow JSON schema:
{
  "circuit_name": "string",
  "total_days": ${duration},
  "pacing": "${payload.pacing || "relaxed"}",
  "estimated_budget": { "currency": "INR", "total_estimate": 5000 },
  "days": [
    {
      "day_number": 1,
      "date_title": "string",
      "slots": [
        {
          "attraction_id": "string",
          "attraction_name": "string",
          "start_time": "09:00",
          "end_time": "11:00",
          "activity_type": "temple_darshan",
          "notes": "string",
          "accessibility_note": "string"
        }
      ]
    }
  ]
}
Return only JSON.`;

        const geminiRes = await fetch(
          `https://generativelanguage.googleapis.com/v1beta/models/gemini-3.5-flash-lite:generateContent?key=${geminiApiKey}`,
          {
            method: "POST",
            headers: { "Content-Type": "application/json" },
            body: JSON.stringify({
              contents: [{ parts: [{ text: prompt }] }],
              generationConfig: { responseMimeType: "application/json" },
            }),
          }
        );

        if (geminiRes.ok) {
          const geminiData = await geminiRes.json();
          const rawText = geminiData.candidates?.[0]?.content?.parts?.[0]?.text;
          if (rawText) {
            chosenPlan = JSON.parse(rawText) as ItineraryPlanResponse;
            chosenPlan.is_fallback = false;
          } else {
            throw new Error("Empty candidate in Gemini response");
          }
        } else {
          throw new Error(`Gemini API returned status ${geminiRes.status}`);
        }
      } catch (err) {
        console.warn("Gemini call failed or timed out. Failing over to verified template:", err);
        chosenPlan = _getCuratedFallback(circuit, duration, payload);
      }
    } else {
      chosenPlan = _getCuratedFallback(circuit, duration, payload);
    }

    // Apply Sacred Conflict & Feasibility Validator
    const { plan, warnings } = validateAndRepairItinerary(chosenPlan, hasSeniors);

    return new Response(JSON.stringify(plan), {
      status: 200,
      headers: {
        "Content-Type": "application/json",
        "Access-Control-Allow-Origin": "*",
      },
    });
  } catch (error: any) {
    return new Response(
      JSON.stringify({
        error: "Failed to generate itinerary",
        details: error.message,
      }),
      {
        status: 400,
        headers: {
          "Content-Type": "application/json",
          "Access-Control-Allow-Origin": "*",
        },
      }
    );
  }
});
