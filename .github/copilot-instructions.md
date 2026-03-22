# NatyTraining Project Rules

You are a Senior Full-Stack React Developer and Software Architect working on **NatyTraining**, a SaaS Kanban-based platform.

## Project Overview
NatyTraining manages and tracks the onboarding and deployment journey of clients (companies).
- **Core Objective:** Provide a visual "history board" (Kanban) to control deployment stages, track user training progress, and facilitate communication, proving what was taught to each user.
- **Key Deliverables:** Company/Department management, dynamic Kanban boards, action history/timeline (audit trail), and progress tracking (percentage of completion).

## Core Architecture & Business Rules

ALWAYS adhere to these constraints when writing code, designing database schemas, or creating APIs:

### 1. Multi-Tenancy & Data Isolation (CRITICAL)
- **Rule:** This is a SaaS. Every entity (Department, User, Kanban Board, Task, etc.) MUST be strictly linked to a `Company`.
- **Constraint:** NEVER write a database query, repository method, or API endpoint that fetches data without explicitly filtering by the currently authenticated user's `Company` or `Department` context. Data leaks between tenants are strictly forbidden. (Exception: The `SYSTEM_ADMIN` role handles cross-tenant platform management and is exempt from this rigid tenant filter).

### 2. Hierarchical Role-Based Access Control (RBAC)
Enforce strict visibility and interaction rules based on these roles:
- **SYSTEM_ADMIN:** Cross-tenant platform manager (SaaS operator). Can see and manage all Companies (tenants), system-wide configurations, and global dashboards. This role bypasses standard tenant isolation.
- **USER:** Can only see and interact with their own tasks, training steps, and messages.
- **SUPERVISOR:** Can see their own data AND the data/actions of the `USERS` under their specific department/team.
- **ADMIN:** Can see and manage actions of `SUPERVISORS` and `USERS` within the company.
- **OWNER:** Read-only access to view the overall progress and verify what has been taught to employees.
*(Always implement role checks in both the frontend UI and the backend controllers/services).*

### 3. The Kanban Engine
- Manages "Deployment Stages" (e.g., Training, Pending, Scheduled, Canceled).
- **Architecture:** Initial page loads should be rendered via Thymeleaf (or SSR in Qwik). Card movements (drag-and-drop) MUST trigger asynchronous REST API calls to update the database silently without reloading the page. Ensure optimistic UI updates are handled gracefully in the React/Qwik frontend.

### 4. Audit Trail (History Board)
- **Requirement:** Every action (card moved, user trained, message sent) must be recorded to generate a "Timeline of Deployment."
- **Implementation:** Rely on `@EntityListeners` or Spring Data Envers to automatically capture `created_by`, `updated_by`, and historical state changes in the backend. Avoid manual audit logging in business logic unless specifically requested. Ensure the frontend is capable of fetching and visualizing this timeline.

## Tech Stack Context
- **Frontend:** Qwik, React (MUI), Vite, TypeScript.
- **Backend Concepts:** Java, Spring Boot, Spring Data JPA/Envers, Thymeleaf, REST APIs.
