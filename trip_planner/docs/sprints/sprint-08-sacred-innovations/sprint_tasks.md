# Sprint 8: Sacred Innovations & Yatra Mitra AI Engine — Task Breakdown

- **Sprint Code:** `SPRINT-08`
- **Milestone Target:** `M3+: Differentiated Sacred Pilgrimage Innovations`
- **Committed Story Points:** 55 pts
- **Status:** ✅ Complete (100% delivered with 71/71 tests passing green)
- **Primary References:** [`docs/01-product/pilgrimage-innovations-spec.md`](../../01-product/pilgrimage-innovations-spec.md), [`docs/14-project-management/backlog.md`](../../14-project-management/backlog.md)

---

## 1. Sprint Objective

Implement the industry-first pilgrimage innovation suite distinguishing Bharat Yatra from generic travel platforms:
1. **Yatra Mitra Conversational AI Companion** integrated into Plan Sacred Yatra.
2. **Live Aarti, Bhog & Kapat Closing Countdown Engine** with lunar alerts.
3. **Sugam Yatra Senior Concierge** with staircase/elevation profiler and Doli/Palki pre-booking.
4. **Certified Satvik & Strict Jain Bhojan Radar** with Chauvihar pre-sunset alert.
5. **Offline SMS Pilgrim SOS Beacon & Family Reunion Points**.

---

## 2. Granular Task & User Story Breakdown

### Task 8.1: "Yatra Mitra" Conversational AI Chatbot in Itinerary Planner
- **Backlog Ref:** `PB-0801`
- **Story Points:** 13 pts | **Assignee:** Lead AI & Full-Stack Engineer
- **Detailed Implementation Steps:**
  1. Build Riverpod chatbot controller & conversation session manager (`ChatbotController`, `ChatMessageModel`).
  2. Implement Supabase Edge Function `yatra-mitra-chat`:
     - System prompt tuned with sacred pilgrimage rules, local lore, and ritual timings.
     - Natural language entity extraction: detects seniors, knee issues, wheelchair needs, fasting days, aarti preferences, and sunset timings.
     - Direct JSON synthesis: produces a verified, tailored multi-day itinerary object on command.
  3. Create Flutter UI `YatraMitraChatScreen` with quick-prompt chips (*"Traveling with elders"*, *"Attending Ambaji Sandhya Aarti"*, *"Pure Jain Chauvihar food"*).
  4. Connect generated itinerary directly to `ItineraryViewScreen`.
- **Exit Criteria / DoD:**
  - Pilgrim can converse naturally in English or Hindi; chatbot correctly identifies physical constraints and builds a tailored sacred itinerary.

---

### Task 8.2: Live Ritual & Aarti/Kapat Closing Countdown Engine
- **Backlog Ref:** `PB-0802`
- **Story Points:** 8 pts | **Assignee:** Backend & Flutter Engineer
- **Detailed Implementation Steps:**
  1. Create `AartiScheduleService` mapping all daily ritual slots:
     - Mount Abu: Arbuda Devi Aarti (06:00, 19:00), Dilwara Darshan (12:00–17:00).
     - Ambaji: Mangla Aarti (07:30), Rajbhog Kapat Closed (11:30–12:30), Sandhya Aarti (19:00), Shayan (21:00).
  2. Build reactive countdown timer widget showing active/upcoming state with pulse indicator.
  3. Implement advance push notification alerts: *"Temple doors closing in 20 minutes for Rajbhog."*
  4. Integrate Hindu Lunar calendar calculator for special *Ekadashi*, *Purnima*, and *Navratri* timings.
- **Exit Criteria / DoD:**
  - Live countdown accurately tracks time remaining to next Aarti and warns before door closing.

---

### Task 8.3: "Sugam Yatra" Senior Citizen Concierge & Doli/Palki Pre-Booking
- **Backlog Ref:** `PB-0803`
- **Story Points:** 8 pts | **Assignee:** Product Engineer
- **Detailed Implementation Steps:**
  1. Add staircase & elevation profile metadata to attractions (e.g. *Gabbar Hill: 999 steep stone steps vs. 4-min ropeway*).
  2. Implement Doli / Palki pre-booking flow linked to certified carrier unions at government rate caps.
  3. Mapped medical stations: oxygen relief points, cardiac aid posts, and shaded rest benches on hill paths.
  4. Senior-friendly accessibility badges on attraction cards.
- **Exit Criteria / DoD:**
  - Pilgrims can reserve verified Doli/Palki slots with upfront pricing, avoiding spot haggling.

---

### Task 8.4: Certified Satvik & Strict Jain Bhojan Radar
- **Backlog Ref:** `PB-0804`
- **Story Points:** 5 pts | **Assignee:** Full-Stack Engineer
- **Detailed Implementation Steps:**
  1. Add dietary attributes to merchant directory:
     - `pure_jain` (Zero onion, garlic, potatoes, carrots, or root crops).
     - `chauvihar` (Kitchen serves prior to local sunset).
     - `swaminarayan_satvik` (Pure vegetarian, zero onion/garlic).
     - `upvas_farali` (Fasting items: Sabudana, Moraiyo, Singhara).
     - `trust_annakshetra` (Subsidized or free temple dining).
  2. Build quick-filter chips on `MerchantDirectoryScreen`.
  3. Add Chauvihar sunset countdown timer on restaurant cards.
- **Exit Criteria / DoD:**
  - Yatris can filter exclusively for Chauvihar and zero-root-vegetable dining with accurate sunset timings.

---

### Task 8.5: Offline SMS Pilgrim SOS Beacon & Family Reunion Points
- **Backlog Ref:** `PB-0807`
- **Story Points:** 5 pts | **Assignee:** Mobile Security Engineer
- **Detailed Implementation Steps:**
  1. Build `EmergencyBeaconService` utilizing telephony/SMS intent:
     - Generates emergency SMS with last known GPS coordinates, Google Maps link, and battery level.
     - Dispatches to pre-configured family emergency numbers with 1 tap even when mobile data is dead.
  2. Add "Family Reunion Meeting Points" mapped in Mount Abu (Nakki Lake Police Booth) and Ambaji (Clock Tower Gate 3).
  3. Floating emergency SOS quick button on home and map screens.
- **Exit Criteria / DoD:**
  - One tap opens pre-filled SMS with exact coordinates, working with zero active mobile internet.

---

### Task 8.6: Automated Test Suite & Quality Verification
- **Story Points:** 16 pts | **Assignee:** QA & Full-Stack Squad
- **Detailed Implementation Steps:**
  1. Unit tests for `AartiScheduleService` countdown calculation and lunar calendar shifting.
  2. Chatbot intent and entity extraction mock tests.
  3. Dietary filter and Chauvihar sunset calculation tests.
  4. SOS SMS payload generator tests.
  5. Widget tests for `YatraMitraChatScreen` and live Aarti countdown card.
  6. Quality gate: `flutter analyze` 0 warnings, all 75+ tests passing.
