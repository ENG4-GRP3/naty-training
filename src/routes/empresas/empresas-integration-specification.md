# Client Management Integration & Technical Specification

This document outlines the architecture, data requirements, API design, and workflow integration for the Client (Company) Management Screen (`/empresas/`), ensuring strict adherence to the NatyTraining multi-tenant architecture and Role-Based Access Control (RBAC).

---

## 1. Workflow Integration & Access Control

The `/empresas/` route serves as the central tenant management dashboard for the SaaS platform. 

*   **Role Requirement:** This screen MUST be strictly restricted to the **`SYSTEM_ADMIN`** role. All other roles (`OWNER`, `ADMIN`, `SUPERVISOR`, `USER`) must be denied access (e.g., returning a 403 Forbidden or redirecting to their respective dashboards).
*   **Purpose:** To oversee, onboard, and manage the lifecycle of client companies (tenants) using the platform.
*   **Core Workflows:**
    1.  **KPI Monitoring:** View high-level metrics of platform adoption (Total, Active, New this month, Pending).
    2.  **Tenant Listing & Filtering:** Browse companies with search capabilities and status filters (All, Active, Inactive, Pending).
    3.  **Onboarding (AddCompanyModal):** Register new client companies into the system, establishing a new isolated tenant environment.
    4.  **Management (Actions):** Edit company details or remove/deactivate tenants.

---

## 2. Data Acquisition (Database Entities)

To populate the Client Management screen, the backend needs to aggregate and retrieve data primarily from the `Company` (Tenant) entity. Since this is a `SYSTEM_ADMIN` view, these specific queries **bypass the standard tenant isolation filter**, querying across all tenants.

### Core Entity: `Company` (Tenant)
*   **Required Fields for Table:** 
    *   `id` (UUID/Long)
    *   `name` (String)
    *   `logo_url` (String - optional)
    *   `cnpj` (String - unique identifier)
    *   `address` (String or relation to an `Address` entity)
    *   `responsible_name` (String or relation to the main `User` with the `OWNER` role for that company)
    *   `status` (Enum: `ACTIVE`, `INACTIVE`, `PENDING`)
    *   `created_at` (Timestamp - used for KPI calculation)

### KPI Aggregations
*   **Total de Empresas:** Count of all `Company` records.
*   **Empresas Ativas:** Count of `Company` records where `status = ACTIVE`.
*   **Novas Empresas (Mês):** Count of `Company` records where `created_at` falls within the current calendar month.
*   **Empresas Pendentes:** Count of `Company` records where `status = PENDING`.

---

## 3. Suggested REST API Routes (Spring Boot)

These endpoints should be secured and restricted to users with the `SYSTEM_ADMIN` authority.

### `GET /api/v1/sysadmin/companies/kpis`
*   **Purpose:** Fetches the summary counts for the 4 top KPI cards.
*   **Auth Logic:** Validates `SYSTEM_ADMIN` role. No tenant filtering.
*   **Response:** 
    ```json
    {
      "total": 10,
      "ativas": 10,
      "novasMes": 10,
      "pendentes": 10
    }
    ```

### `GET /api/v1/sysadmin/companies`
*   **Purpose:** Fetches the data for the companies table.
*   **Query Params:** 
    *   `?status=ACTIVE|INACTIVE|PENDING` (Driven by the filter pills)
    *   `?search=term` (Driven by the search input, matching name or CNPJ)
    *   `?page=0&size=10` (Pagination)
*   **Auth Logic:** Validates `SYSTEM_ADMIN` role.
*   **Response:** Paginated list of `Company` DTOs including the responsible person's name.

### `POST /api/v1/sysadmin/companies`
*   **Purpose:** Creates a new company (tenant) in the system. Triggers backend tenant initialization (e.g., creating default departments or the initial `OWNER` user).
*   **Payload:** `{ "name": "...", "cnpj": "...", "address": "...", "responsibleName": "..." }`
*   **Auth Logic:** Validates `SYSTEM_ADMIN` role.

### `PUT /api/v1/sysadmin/companies/{id}`
*   **Purpose:** Updates existing company details (triggered by the Edit action).
*   **Payload:** Partial or full `Company` update DTO.
*   **Auth Logic:** Validates `SYSTEM_ADMIN` role.

### `DELETE /api/v1/sysadmin/companies/{id}`
*   **Purpose:** Soft-deletes or sets the company status to `INACTIVE`.
*   **Auth Logic:** Validates `SYSTEM_ADMIN` role. Prevents accidental hard-deletion of tenant data to preserve audit trails.

---

## 4. Frontend Integration Workflow (Qwik)

1.  **Server-Side Rendering (SSR) via `routeLoader$`:**
    *   In `src/routes/empresas/index.tsx`, implement `routeLoader$` functions to fetch the KPIs and the initial list of companies (defaulting to "Todas") during SSR. This ensures fast initial load times and no layout shifts.
    *   The loader must verify the `SYSTEM_ADMIN` role from the user's session cookie. If not an admin, immediately redirect to a safe route (e.g., `/login` or `/dashboard`).
2.  **Client-Side Interactivity (Qwik Signals & Tasks):**
    *   **Filtering & Searching:** Use Qwik `useTask$` to watch changes to the search input and filter pills (e.g., "Ativas", "Pendentes"). When these signals change, trigger a data refetch via a `server$()` function or standard API call, updating the table Reactively.
    *   **Add Company Modal:** The `AddCompanyModal` component takes care of the form submission. Upon successful creation, the modal should close and the parent component (`index.tsx`) should re-fetch or optimistically add the new company to the table and update the KPIs.
    *   **Actions:** Clicking Edit/Delete will trigger modal prompts or direct API calls (`PUT`/`DELETE`). Optimistic UI updates should be applied to remove/update the row instantly while the background request is processed.
