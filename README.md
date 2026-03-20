# NatyTraining

**NatyTraining** is a SaaS Kanban-based platform used to manage and track the onboarding and deployment journey of clients (companies). It provides a visual "history board" (Kanban) to control deployment stages, track user training progress, and facilitate communication, proving what was taught to each user.

## 🚀 Key Deliverables
- **Company & Department Management**
- **Dynamic Kanban Boards**
- **Action History & Timeline (Audit Trail)**
- **Progress Tracking (Percentage of Completion)**

## 🏗 Architecture & Tech Stack

### Frontend
- **Framework:** Qwik & React (with MUI components) via Vite.
- **Language:** TypeScript.
- **Routing/Rendering:** Initial page loads are rendered via Thymeleaf (or Qwik SSR). 
- **Interactivity:** Card movements (drag-and-drop) trigger asynchronous REST API calls to update the database silently without reloading the page, using optimistic UI updates.

### Backend
- **Framework:** Java / Spring Boot.
- **Database Access:** Spring Data JPA.
- **Audit/History:** Spring Data Envers & @EntityListeners to automatically capture created_by, updated_by, and state changes.
- **API:** REST APIs.
- **Templating:** Thymeleaf.

## 🛡️ Core Business Rules

1. **Multi-Tenancy & Data Isolation (CRITICAL)**
   - This is a SaaS. Every entity (Department, User, Kanban Board, Task, etc.) MUST be strictly linked to a Company.
   - Never write a database query, repository method, or API endpoint that fetches data without explicitly filtering by the currently authenticated user's Company or Department context. Data leaks between tenants are strictly forbidden.

2. **Hierarchical Role-Based Access Control (RBAC)**
   - **USER:** Can only see and interact with their own tasks, training steps, and messages.
   - **SUPERVISOR:** Can see their own data AND the data/actions of the USERS under their specific department/team.
   - **ADMIN:** Can see and manage actions of SUPERVISORS and USERS within the company.
   - **OWNER:** Read-only access to view the overall progress and verify what has been taught to employees.

3. **Audit Trail (History Board)**
   - Every action (card moved, user trained, message sent) must be recorded to generate a "Timeline of Deployment."
   - Avoid manual audit logging in business logic unless specifically requested. Rely on @EntityListeners or Spring Data Envers.

## 🛠 Developer Workflow & Collaboration

### 1. Project Management
- **Jira:** Used for task organization, tracking development stages, and generating progress charts. Ensure your commits and branches reference the Jira Ticket ID (e.g., NT-123-add-kanban-board).
- **Google Drive:** Used for sharing and storing project-related files and documentation.

### 2. Version Control (GitHub)
- **Repository:** ENG3-GRP3/naty-training
- **Branching Strategy:**
  - master: Production-ready code.
  - develop: Integration branch for features.
  - Feature branches: feature/NT-123-short-description
- **Pull Requests:** Require at least one approval before merging. PRs must pass all CI/CD checks.

### 3. Getting Started

**Clone the repository:**
`bash
git clone https://github.com/ENG3-GRP3/naty-training.git
cd naty-training
`

**Frontend Setup (Qwik/React):**
`bash
npm install
npm run dev
`

**Backend Setup (Spring Boot):**
1. Ensure you have Java 17+ installed.
2. Configure your local database credentials in your application-dev.yml (or equivalent).
3. Run the Spring Boot application via your IDE or terminal wrapper (e.g., ./mvnw spring-boot:run).

### 4. Code Guidelines
- **Copilot Instructions:** We use a .github/copilot-instructions.md configuration. If you use GitHub Copilot, it will automatically enforce our architectural rules.
- **Commits:** Write clear, concise commit messages linking Jira tickets.
- **Testing:** Always ensure that new features implement RBAC checks and Multi-tenancy isolation in their respective tests.

---

