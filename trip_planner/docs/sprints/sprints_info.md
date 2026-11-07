# Bharat Yatra / Trip Planner — Master Sprint Information & Tracking

> **File:** `docs/sprints/sprints_info.md`  
> **Authority:** Derived from [`docs/14-project-management/sprint-plan.md`](../14-project-management/sprint-plan.md), [`backlog.md`](../14-project-management/backlog.md), and [`milestone-plan.md`](../14-project-management/milestone-plan.md).  
> **Cadence:** Two-week fixed sprints.  
> **Squad Capacity:** 6 Engineers (~45 to 55 story points per sprint).  
> **Current Sprint:** Sprint 1 (Ready to Begin).

---

## 1. Executive Summary

While all 184 architectural, product, and technical specifications (Milestone 0) are 100% complete, application codebase execution proceeds across **7 targeted sprints** from foundational platform setup to public production launch.

```mermaid
flowchart TD
    S0["Pre-Sprint: Milestone 0 Docs (100% Complete)"] --> S1["Sprint 1: Foundation & Auth (48 pts)"]
    S1 --> S2["Sprint 2: Discovery & Master Data (52 pts)"]
    S2 --> S3["Sprint 3: AI Engine & Sacred Validation (50 pts)"]
    S3 --> S4["Sprint 4: Offline Engine & Routing (46 pts)"]
    S4 --> S5["Sprint 5: Merchant KYC & Lead Enquiries (50 pts)"]
    S5 --> S6["Sprint 6: Commercial Bookings & Payments (54 pts)"]
    S6 --> S7["Sprint 7: Hardening, Security & Launch (42 pts)"]
    S7 --> S8["Sprint 8: Sacred Innovations & Yatra Mitra AI (55 pts)"]
```

---

## 2. Sprint Roadmap & Status Matrix

| Sprint | Code / Name | Target Milestone | Planned Points | Status | Primary Focus |
| :---: | :--- | :---: | :---: | :---: | :--- |
| **Sprint 1** | Foundation & Auth | M1 | 48 | ✅ **Complete** | Flutter app shell, Supabase migrations, Google 1-Tap OAuth & pilgrim profile onboarding, trilingual localization. |
| **Sprint 2** | Discovery & Master Data | M1 | 52 | ✅ **Complete** | Mount Abu / Ambaji POI seeds, PostGIS queries, Flutter discovery cards, CI/CD pipeline. |
| **Sprint 3** | AI Generation & Rules | M2 | 50 | ✅ **Complete** | LLM Edge Function proxy, JSON schema validation, sacred conflict engine, deterministic fallback templates, Flutter Trip Planner UI. |
| **Sprint 4** | Offline Engine & Routing | M2 | 46 | ✅ **Complete** | Drift/SQLite & local JSON caching, FlutterMap route polylines & temple pins, SyncQueue offline mutations, WCAG AA accessibility. |
| **Sprint 5** | Merchant KYC & Enquiries | M3 | 50 | ✅ **Complete** | Vendor onboarding, private storage bucket, lead enquiry forms, crowd reporting. |
| **Sprint 6** | Bookings & Payments | M3 | 54 | ✅ **Complete** | Booking state machine, concurrency lock, Razorpay checkout & webhook reconciliation, tiered refunds, customer dispute desk. |
| **Sprint 7** | Hardening & Store Launch| M4 | 42 | ⏳ **Next Up** | E2E Patrol/Maestro tests, DAST security review, ORR sign-off, Play/App Store submission. |
| **Sprint 8** | Sacred Innovations & Yatra Mitra AI | M3+ | 55 | ✅ **Complete** | Conversational AI Chatbot in planner, live Aarti countdown & Kapat closing tracker, Sugam Yatra Doli/Palki pre-booking, strict Jain Chauvihar radar, offline SMS SOS beacon. |

---

## 3. Sprint Directory Organization

Each sprint has a dedicated subdirectory under `docs/sprints/` containing a `sprint_tasks.md` breakdown detailing exact story points, tasks, implementation steps, and acceptance criteria:

- [`sprint-01-foundation-auth/sprint_tasks.md`](./sprint-01-foundation-auth/sprint_tasks.md)
- [`sprint-02-discovery-master-data/sprint_tasks.md`](./sprint-02-discovery-master-data/sprint_tasks.md)
- [`sprint-03-ai-engine-rules/sprint_tasks.md`](./sprint-03-ai-engine-rules/sprint_tasks.md)
- [`sprint-04-offline-routing/sprint_tasks.md`](./sprint-04-offline-routing/sprint_tasks.md)
- [`sprint-05-merchant-kyc-discovery/sprint_tasks.md`](./sprint-05-merchant-kyc-discovery/sprint_tasks.md)
- [`sprint-06-bookings-payments/sprint_tasks.md`](./sprint-06-bookings-payments/sprint_tasks.md)
- [`sprint-07-hardening-launch/sprint_tasks.md`](./sprint-07-hardening-launch/sprint_tasks.md)
- [`sprint-08-sacred-innovations/sprint_tasks.md`](./sprint-08-sacred-innovations/sprint_tasks.md)
