# Dashboard Integration & Technical Specification

This document outlines the architecture, data requirements, API design, and workflow integration for the Core Dashboard & History Board (`/dashboard`), ensuring strict adherence to the NatyTraining multi-tenant architecture and Role-Based Access Control (RBAC).

---

## 1. Role-Based UI & Data Adaptation

The dashboard must dynamically adapt its data scope and interactive elements based on the authenticated user's role. These rules must be enforced **both** in the Qwik frontend (UI rendering) and the Spring Boot backend (data filtering and authorization).

| Role | Scope / Data Visibility | UI Adaptation |
| :--- | :--- | :--- |
| **SYSTEM_ADMIN** | **Global (Cross-Tenant)** | Can see and use the "Empresa" (Company) filter at the top. Data is fetched for the selected company. Has full action permissions. |
| **OWNER** | **Company-Wide** | **Read-Only access.** Can see KPIs, the full timeline, and the user list. Action buttons (Edit/Delete icons) in the table MUST be hidden or disabled. |
| **ADMIN** | **Company-Wide** | **Full access.** Sees all departments within the company. Action buttons are visible and enabled to manage user states. |
| **SUPERVISOR** | **Department-Level** | **Filtered access.** KPIs, Timeline, and Table ONLY display data for users belonging to their specific Department (e.g., "Comercial"). Action buttons are enabled. |
| **USER** | **Personal Tasks Only** | **No access to this dashboard.** Attempting to access `/dashboard` should redirect them to a personal view (e.g., `/my-tasks`) or return a 403 Forbidden. |

---

## 2. Data Acquisition (Database Entities)

To populate the dashboard, the backend needs to aggregate data across several core entities. All queries MUST strictly filter by `company_id` (and `department_id` if the user is a SUPERVISOR).

1.  **Timeline / Audit Trail (`TaskHistory` / Spring Data Envers)**
    *   **Required Fields:** `task_id`, `task_title`, `company_name`, `previous_status`, `new_status`, `updated_by` (Responsible User), `updated_at` (Date & Time), `description`/`comments`.
    *   *Note:* If using Spring Data Envers, history revisions need to be queried and mapped to DTOs. Alternatively, a dedicated `AuditLog` or `TaskHistory` table can be queried directly.
2.  **KPIs (Aggregated Metrics)**
    *   Counts of user training tasks grouped by `DeploymentStage` / `Status` (Agendados, Pendentes, Treinados, Cancelados).
3.  **User Training Management (Table Data)**
    *   **Required Fields:** `company_name` (or logo), `user_name`, `department_name`, `current_status`, `last_updated_at`.
    *   **Joins:** Requires joining `User`, `Department`, `Company`, and the `UserTrainingTask` or `DeploymentBoard` entity.

---

## 3. Suggested REST API Routes (Spring Boot)

To support the Qwik frontend SSR and dynamic tabs, the following endpoints should be implemented in the backend. 

### `GET /api/v1/dashboard/kpis`
*   **Purpose:** Fetches the summary counts for the 4 top cards.
*   **Auth Logic:** Extracts tenant from the JWT/Session. If `SUPERVISOR`, adds `WHERE department_id = X`. If `SYSTEM_ADMIN`, requires a `?companyId=Y` query param.
*   **Response:** `{ "agendados": 10, "pendentes": 5, "treinados": 42, "cancelados": 1 }`

### `GET /api/v1/dashboard/timeline`
*   **Purpose:** Fetches the chronological audit trail for the left sidebar.
*   **Query Params:** `?limit=20&offset=0` (Pagination/Infinite scroll).
*   **Auth Logic:** Tenant-isolated.
*   **Response:** Array of audit events containing date, time, status transition, and responsible user.

### `GET /api/v1/dashboard/training-records`
*   **Purpose:** Fetches the data for the bottom right table.
*   **Query Params:** 
    *   `?status=PENDING` (Driven by the active tab: Todas, Agendadas, etc.)
    *   `?page=0&size=10` (Pagination)
*   **Response:** Paginated list of users with their department, company context, and current training status.

### `PATCH /api/v1/training-records/{id}/status`
*   **Purpose:** Updates a user's training status when an ADMIN or SUPERVISOR clicks an action button.
*   **Auth Logic:** Rejects requests from `OWNER` or `USER`. Verifies the record belongs to the caller's tenant/department.

---

## 4. Frontend Integration Workflow (Qwik)

1.  **Server-Side Rendering (SSR) via `routeLoader$`:**
    *   In `src/routes/dashboard/index.tsx`, implement `routeLoader$` functions to fetch the KPIs, initial Timeline, and "Todas" Table Data directly during the SSR phase. This guarantees a fast, SEO-friendly initial load without layout shift.
    *   The loaders must forward the user's authentication cookie/token to the Java backend.
2.  **Role Verification in Frontend:**
    *   A `useAuth()` or user context should provide the current user's role.
    *   **Conditional Rendering:** 
        *   `{user.role === 'SYSTEM_ADMIN' && <CompanyFilter />}`
        *   `{['ADMIN', 'SUPERVISOR', 'SYSTEM_ADMIN'].includes(user.role) && <ActionButtons />}`
3.  **Client-Side Interactivity (Optimistic UI):**
    *   When switching tabs (e.g., from "Todas" to "Pendentes"), use a Qwik `server$()`, `useResource$()`, or standard `fetch` call to retrieve the filtered table data asynchronously without reloading the page.
    *   If an ADMIN edits a status, optimistic UI updates should immediately reflect the change in the table and KPIs, while a background API request commits the change to the database.

---

## 5. Security & Isolation Checklist
- [ ] **Backend Tenant Filter:** Ensure a `@Filter` (Hibernate) or AOP aspect automatically intercepts all `/api/v1/dashboard/*` queries to append `company_id = ?`.
- [ ] **Role Guards:** Add `@PreAuthorize("hasAnyRole('ADMIN', 'SUPERVISOR', 'OWNER', 'SYSTEM_ADMIN')")` to the dashboard controllers.
- [ ] **Route Guard (Qwik):** Add a middleware in `/dashboard/layout.tsx` or `index.tsx` to redirect `USER` roles away from this page.