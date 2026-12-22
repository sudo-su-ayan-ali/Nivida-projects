# VRLearners – Interactive Animation-Based Learning Platform

## 1. Project Overview

VRLearners is a multi-tenant educational platform designed to make learning more interactive, engaging, and measurable through animation-based education.

Unlike traditional learning management systems that primarily depend on videos, PDFs, and text-based materials, VRLearners focuses on interactive animations, student engagement, learning checkpoints, AI-powered assessments, and personalized learning progress.

The platform allows students to understand complex educational concepts by interacting with animations, completing checkpoints, answering questions, and receiving instant feedback.

The system also provides teachers and administrators with tools to monitor student performance and analyze learning outcomes.

### Core Idea

**Learn → Interact → Understand → Evaluate → Improve**

---

## 2. Project Objectives

- Make complex educational concepts easier to understand through interactive animations.
- Provide an engaging learning experience.
- Measure student understanding through learning checkpoints.
- Generate relevant questions using AI.
- Automatically evaluate student answers.
- Provide instant feedback and explanations.
- Track individual student learning progress.
- Provide teachers with student performance analytics.
- Support multiple educational organizations through a multi-tenant architecture.

---

## 3. User Roles and Responsibilities

VRLearners follows a Role-Based Access Control (RBAC) system.

| Role | Responsibilities |
|---|---|
| Super Admin | Manages the entire platform, reviews organization applications, approves organizations and creates Master Admin accounts. |
| Master Admin | Manages an approved educational organization. |
| Admin | Handles organization-level operations. |
| Teacher | Manages courses, lessons, students and assessments. |
| Student | Accesses learning content and completes assessments. |

Each user receives permissions according to their assigned role.

The platform uses tenant isolation to ensure that one organization's private data cannot be accessed by another organization.

---

## 4. Organization Registration and Master Admin Onboarding

### Overview

VRLearners will not allow public self-registration for the Master Admin role.

Instead, an educational organization must first submit an application through the public registration form.

The Super Admin reviews the application. Only after approval will the platform create the organization and its Master Admin account.

### Complete Onboarding Workflow

Organization Registration Form

↓

Application Submission

↓

Application Stored in Database

↓

Super Admin Reviews Application

↓

Application Approved or Rejected

↓

If Approved: Create Organization (Tenant)

↓

Create Master Admin Account

↓

Assign Master Admin Role

↓

Associate Master Admin with Organization

↓

Send Secure Account Setup Instructions

↓

Master Admin Sets Personal Password

↓

Master Admin Logs In

↓

Access Organization Dashboard

### 4.1 Organization Registration Form

The public website will provide an organization registration form.

The applicant will submit the following information.

**A. Organization Information**

| Field | Description |
|---|---|
| Organization Name | Name of the educational institution |
| Organization Type | School, College, Coaching Institute, University or Other |
| Official Email | Organization's official email address |
| Contact Number | Organization contact number |
| Address | Complete organization address |

**B. Applicant / Proposed Master Admin Information**

| Field | Description |
|---|---|
| Full Name | Name of the applicant |
| Email Address | Applicant's email address |
| Designation | Principal, Director, Owner or Other |
| Reason for Joining | Explanation of why the organization wants to join VRLearners |

The person submitting the application will be considered the proposed Master Admin.

The application form will not directly create an authenticated user account or grant platform access.

### 4.2 Application Submission

When the applicant submits the form:

1. Validate all submitted information.
2. Verify the applicant's email address where required.
3. Check for duplicate applications.
4. Store the application in `organization_requests`.
5. Assign the initial status as `pending`.
6. Generate a unique application ID.
7. Make the application available in the Super Admin dashboard.

### 4.3 Super Admin Application Review

The Super Admin will have an Organization Requests section in the platform dashboard.

The Super Admin can:

- View all submitted applications.
- Open individual applications.
- Review organization information.
- Verify applicant information.
- Approve applications.
- Reject applications.
- Add internal review notes.
- Provide a rejection reason.
- Track application history.

The Super Admin is the only role authorized to approve or reject organization registration requests.

### 4.4 Application Approval

When the Super Admin approves an application, the backend begins the account provisioning process.

The backend performs the following operations:

1. Verify that the requesting user is an authorized Super Admin.
2. Verify that the application is eligible for approval.
3. Update the application status to `approved`.
4. Create a new organization record in `public.tenants`.
5. Generate a unique tenant UUID.
6. Retrieve the `master_admin` role from `public.roles`.
7. Create the Master Admin's Supabase Auth account through a trusted backend operation.
8. Create the corresponding profile in `public.users`.
9. Associate the user with the newly created tenant.
10. Assign the Master Admin role.
11. Link the created tenant ID to the organization application.
12. Initiate secure account setup instructions.
13. Update the application status to `provisioned` after successful account creation.

The entire provisioning process must be designed to handle failures safely and avoid duplicate tenant or user creation.

### 4.5 Master Admin Account Creation

After approval, the Super Admin authorizes the creation of the Master Admin account.

The system generates or assigns the account identifier.

**Important security decision:**

The Super Admin should not create or know the permanent password of the Master Admin.

Instead, the platform will:

- Create the Supabase Auth account.
- Generate a secure account setup or invitation process.
- Send a time-limited setup link to the applicant's verified email.
- Allow the Master Admin to establish their own password.
- Require password setup before normal dashboard access.

The Master Admin can subsequently change their password through account settings.

Passwords must never be stored in plaintext in the database.

### 4.6 Application Rejection

If the Super Admin rejects an application:

1. Update the application status to `rejected`.
2. Store the rejection reason.
3. Record the reviewing Super Admin.
4. Record the review timestamp.
5. Notify the applicant through email.

A rejected application must not automatically create a tenant or Master Admin account.

### 4.7 Application Status Lifecycle

| Status | Description |
|---|---|
| `pending` | Application submitted successfully. |
| `under_review` | Super Admin is reviewing the application. |
| `approved` | Application has been approved. |
| `rejected` | Application has been declined. |
| `provisioning` | Tenant and Master Admin account creation is in progress. |
| `provisioned` | Organization and Master Admin account have been created successfully. |
| `failed` | Provisioning encountered an error and requires attention. |

### 4.8 Master Admin Login

After successful account provisioning and password setup:

1. Master Admin opens the VRLearners login page.
2. Enters the assigned login identifier or registered email.
3. Enters the personal password.
4. Supabase Auth authenticates the account.
5. The Custom Access Token Hook retrieves the user's tenant ID and role.
6. JWT claims are generated.
7. Backend authorization verifies the role and tenant.
8. Master Admin enters the organization dashboard.

The Master Admin can subsequently change their password through the account settings.

---

## 5. Complete Student Learning Workflow

The main learning lifecycle of VRLearners follows these steps.

### Step 1: Authentication

- Student logs into the platform.
- Supabase Auth verifies the user's identity.
- The backend identifies the user's organization.
- Role-based permissions determine available resources.

### Step 2: Course Selection

The student accesses enrolled courses.

Learning hierarchy:

Course → Module → Lesson → Animation

Example:

- Course: Physics
- Module: Mechanics
- Lesson: Newton's Laws of Motion
- Animation: Newton's First Law Demonstration

### Step 3: Interactive Animation

The student launches an interactive educational animation.

Possible interactions include:

- Clicking objects.
- Dragging elements.
- Rotating 3D models.
- Changing simulation parameters.
- Exploring different scenarios.

The animation runs on the client side, while the backend manages animation metadata, configurations, learning objectives and relevant student activity.

### Step 4: Learning Checkpoints

Checkpoints are placed at important stages of an animation.

Their purpose is to verify whether the student understands the concept.

The animation may pause and display a question before allowing the student to continue.

### Step 5: AI Question Engine

The question engine provides questions related to the current lesson and checkpoint.

**Existing Question Retrieval**

The backend searches for suitable questions already available in the database.

**AI Question Generation**

If suitable questions are unavailable, the backend requests new questions from an external Large Language Model (LLM).

Generated questions must be validated before being delivered to students.

### Step 6: Student Answers

Students receive questions and submit their answers.

Supported question types can include:

- Multiple Choice Questions (MCQs).
- Multiple Select Questions.
- True or False.
- Other structured question formats.

### Step 7: Backend Grading

The backend evaluates submitted answers.

It calculates:

- Correct answers.
- Incorrect answers.
- Total marks.
- Accuracy percentage.
- Attempt count.
- Time taken.

Correct answers and answer keys remain protected on the backend.

### Step 8: Feedback

Students receive feedback based on their performance.

Feedback includes:

- Correct or incorrect status.
- Correct answer.
- Explanation.
- Assessment score.
- Suggestions for improvement.

### Step 9: Learning Progress

The backend updates student learning progress.

It tracks:

- Course completion.
- Module completion.
- Lesson completion.
- Checkpoint performance.
- Assessment history.
- Learning attempts.
- Weak topics.

### Step 10: Analytics

The platform provides analytics at three levels.

**Student Analytics**
- Personal learning progress.
- Assessment performance.
- Weak topics.
- Learning history.

**Teacher Analytics**
- Student performance.
- Class progress.
- Difficult topics.
- Assessment results.

**Admin Analytics**
- Organization-wide performance.
- Course statistics.
- Student activity.
- Learning reports.

---

## 6. System Architecture

VRLearners follows a modular backend architecture.

### High-Level Architecture

Flutter / Web / Animation Client

↓

Dart Backend – Modular Monolith

↓

Supabase Backend Services

↓

External AI / LLM Provider

### Architecture Components

**Frontend**
- Flutter application.
- Web application.
- Interactive animation engine.

**Backend**
- Dart.
- Clean Architecture.
- Modular Monolith.
- REST API and controlled service operations.

**Database**
- Supabase PostgreSQL.

**Authentication**
- Supabase Auth.
- JWT-based authentication.
- Role-Based Access Control.

**Security**
- Row Level Security (RLS).
- Tenant isolation.
- Permission validation.
- Protected assessment answer keys.

**Additional Services**
- Supabase Storage.
- Supabase Realtime.
- External LLM integration.

---

## 7. Backend Modules

The backend is divided into independent functional modules.

| Module | Responsibility |
|---|---|
| Authentication | User authentication and identity management. |
| Tenant | Organization and tenant management. |
| Organization Requests | Organization applications, review and approval. |
| User | User profiles and account management. |
| Role & Permission | Access control and authorization. |
| Course | Course management. |
| Module | Course module management. |
| Lesson | Lesson management. |
| Animation | Animation metadata and configurations. |
| Scene | Animation scene management. |
| Checkpoint | Learning checkpoint management. |
| Session | Student learning sessions. |
| Event | Student interaction event tracking. |
| AI Question | Question retrieval and generation. |
| Assessment | Assessment management. |
| Attempt | Assessment attempts. |
| Answer | Student answer submissions. |
| Grading | Answer evaluation and scoring. |
| Progress | Student learning progress. |
| Analytics | Learning performance and reports. |

---

## 8. Database Design – Main Entities

The database is designed around the organization and learning lifecycle.

### Organization Management

- tenants
- users
- roles
- permissions
- organization_requests

### Learning Management

- courses
- modules
- lessons
- course_enrollments

### Animation Management

- animations
- scenes
- animation_configurations

### Learning Interaction

- checkpoints
- learning_sessions
- learning_events

### AI Question Management

- questions
- question_sets
- question_options

### Assessment Management

- assessments
- assessment_attempts
- student_answers
- scoring_results

### Progress and Analytics

- lesson_progress
- module_progress
- course_progress
- analytics_events

These are proposed logical entities. The final database schema will be implemented and refined phase by phase.

### 8.1 Organization Requests Table

A new `public.organization_requests` table will manage organization registration applications.

| Column | Purpose |
|---|---|
| id | Application UUID |
| organization_name | Institution name |
| organization_type | Institution category |
| organization_email | Official email |
| contact_number | Contact number |
| address | Organization address |
| applicant_name | Proposed Master Admin name |
| applicant_email | Applicant email |
| designation | Applicant designation |
| reason | Application reason |
| status | Application status |
| reviewed_by | Super Admin user ID |
| reviewed_at | Review timestamp |
| rejection_reason | Rejection explanation |
| tenant_id | Created tenant ID |
| created_at | Application date |

The application table stores registration requests, not active user credentials.

### 8.2 Relationship Between Existing Tables

The existing tables remain:

**`public.tenants`**
- Stores educational organization information.
- Each tenant has a unique UUID.

**`public.users`**
- Stores user profile information.
- Contains the Supabase Auth user ID.
- Contains `tenant_id`.
- Contains `role_id`.

**`public.roles`**
- Stores available platform roles.
- Includes Super Admin, Master Admin, Admin, Teacher and Student.

A user belonging to one organization can be associated with that tenant through `public.users.tenant_id`.

A separate `tenant_members` table is not required for this single-tenant-per-user design.

---

## 9. Multi-Tenant Architecture

VRLearners is designed as a multi-tenant SaaS platform.

A tenant represents an educational organization.

For example:

- Organization A – School.
- Organization B – Coaching Institute.
- Organization C – Educational Institution.

Each organization manages its own students, teachers, courses and learning data.

### Tenant Isolation

The platform uses PostgreSQL Row Level Security (RLS) to enforce data access restrictions.

The system validates:

- Authenticated user ID.
- Tenant ID.
- Role.
- Required permissions.

A user from one tenant must not be able to access another tenant's private records.

---

## 10. AI Integration

AI is an important component of VRLearners, but it is integrated after the core learning infrastructure.

### AI Responsibilities

- Generate educational questions.
- Generate explanations.
- Adjust question difficulty.
- Provide learning recommendations.
- Identify weak learning areas.
- Support personalized learning.

### AI Question Generation Flow

Student reaches checkpoint.

↓

Backend checks existing questions.

↓

Suitable questions available?

- Yes: Retrieve existing questions.
- No: Request AI-generated questions.

↓

Validate generated questions.

↓

Store approved questions if appropriate.

↓

Deliver questions to student.

AI requests are handled through the Dart backend rather than directly from the frontend.

---

## 11. Development Roadmap

Development is divided into nine major phases.

### Phase 1 – Foundation
- Dart backend project setup.
- Clean Architecture.
- Folder structure.
- Environment configuration.
- Supabase connection.

### Phase 2 – Authentication and Multi-Tenancy
- Authentication.
- User management.
- Tenant management.
- Organization registration applications.
- Super Admin application review.
- Organization approval and rejection.
- Master Admin account provisioning.
- Roles and permissions.
- JWT custom claims.
- Row Level Security.
- Tenant isolation.

### Phase 3 – Learning Management System
- Course management.
- Module management.
- Lesson management.
- Animation management.
- Scene management.
- Checkpoints.
- Learning sessions.

### Phase 4 – AI Question Engine
- Question database.
- Question retrieval.
- AI integration.
- Question generation.
- Question validation.

### Phase 5 – Assessment Engine
- Assessment management.
- Student submissions.
- Answer evaluation.
- Scoring.
- Feedback generation.

### Phase 6 – Progress and Analytics
- Learning progress.
- Lesson completion.
- Course completion.
- Student analytics.
- Teacher analytics.

### Phase 7 – Additional Features
- Assignments.
- Live workshops.
- Notifications.
- Additional learning resources.

### Phase 8 – SaaS Management
- Subscription management.
- Organization plans.
- Billing integration.
- Usage management.

### Phase 9 – Advanced AI
- Personalized learning.
- Adaptive question difficulty.
- Intelligent recommendations.
- Advanced learning analytics.

---

## 12. Security Considerations

Security is a core requirement.

1. Authenticate users before accessing protected resources.
2. Apply role-based authorization.
3. Enforce tenant-level data isolation.
4. Use PostgreSQL Row Level Security.
5. Keep service-role credentials on trusted server-side environments.
6. Protect assessment answer keys.
7. Validate all incoming requests.
8. Validate AI-generated content.
9. Apply rate limits to sensitive operations.
10. Maintain relevant audit and activity records.
11. Restrict organization approval to authorized Super Admins.
12. Prevent unauthorized Master Admin account creation.
13. Use secure, time-limited account setup links.
14. Never store plaintext passwords.
15. Make organization provisioning safe against duplicate requests and partial failures.

---

## 13. Technology Stack

| Component | Technology |
|---|---|
| Frontend | Flutter |
| Web Application | Flutter Web |
| Backend Language | Dart |
| Backend Architecture | Clean Architecture / Modular Monolith |
| Database | PostgreSQL |
| Backend as a Service | Supabase |
| Authentication | Supabase Auth |
| File Storage | Supabase Storage |
| Realtime | Supabase Realtime |
| Database Security | PostgreSQL RLS |
| AI Integration | External LLM API |
| API Communication | REST |

### Important Architectural Decision

VRLearners will use Supabase as its Backend-as-a-Service platform.

The project will not initially introduce a separately managed traditional backend infrastructure or microservices architecture.

Dart will be used for backend application logic and integrations where required.

---

## 14. Future Scope

Future enhancements may include:

- Advanced 3D educational animations.
- Virtual reality learning experiences.
- Personalized AI tutors.
- Adaptive learning paths.
- Voice-based learning interactions.
- Multilingual educational content.
- Advanced student performance predictions.
- Gamification and achievement systems.
- Institution-level reporting.

---

## 15. Project Philosophy

VRLearners is built around one central belief:

**Students should not just watch and memorize educational concepts. They should interact with them, understand them, and demonstrate what they have learned.**

The platform combines interactive animation, structured learning, AI-powered assessments, and measurable progress to create a more engaging educational experience.

---

## 16. Conclusion

VRLearners aims to transform traditional digital education into an interactive and measurable learning experience.

The platform combines:

- Controlled organization onboarding.
- Super Admin approval.
- Secure Master Admin account provisioning.
- Multi-tenant organization management.
- Interactive animation-based learning.
- AI-powered assessments.
- Automated grading and feedback.
- Student progress tracking.
- Learning analytics.

By combining Flutter, Dart, Supabase, PostgreSQL and AI integration, the platform provides a foundation for a scalable multi-tenant educational SaaS product.

Development will follow a structured phase-by-phase approach, prioritizing architecture, security, organization onboarding and core learning functionality before introducing advanced AI capabilities.

---

## Project Information

**Project Name:** VRLearners

**Project Type:** Multi-Tenant Educational SaaS Platform

**Primary Focus:** Interactive Animation-Based Learning

**Backend Language:** Dart

**Database:** PostgreSQL

**BaaS:** Supabase

**Authentication:** Supabase Auth

**Architecture:** Clean Architecture / Modular Monolith

**Organization Onboarding:** Application-Based with Super Admin Approval

**Master Admin Creation:** Super Admin-Controlled Provisioning

**Development Approach:** Phase-Based Implementation
