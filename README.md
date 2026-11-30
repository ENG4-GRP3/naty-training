# NatyTraining

**NatyTraining** is a SaaS Kanban-based platform used to manage and track the onboarding and deployment journey of clients (companies). It provides a visual "history board" (Kanban) to control deployment stages, track user training progress, and facilitate communication, proving what was taught to each user.

## Key Deliverables
- **Company & Department Management**
- **Dynamic Kanban Boards**
- **Action History & Timeline (Audit Trail)**
- **Progress Tracking (Percentage of Completion)**

## Architecture & Tech Stack

### Frontend
- **Framework:** Qwik & React (with MUI components) via Vite.
- **Language:** TypeScript.
- **Routing/Rendering:** Initial page loads are rendered via Thymeleaf (or Qwik SSR). 
- **Interactivity:** Card movements (drag-and-drop) trigger asynchronous REST API calls to update the database silently without reloading the page, using optimistic UI updates.

### Mobile
- **Framework:** Flutter (Dart), targeting Android and iOS.
- **Architecture:** MVVM — Views and ViewModels in `ui/`, repositories and API clients in `data/`.
- **State/DI:** Riverpod for UI state, get_it for the data-layer singletons.
- **Networking:** Dio + Retrofit, with JWT attached and silently refreshed by an interceptor.
- **Models:** freezed + json_serializable (generated via build_runner).
- See [`mobile/README.md`](mobile/README.md) for setup, the code-generation step and dependency pinning notes.

### Backend
- **Framework:** Java / Spring Boot.
- **Database Access:** Spring Data JPA.
- **Audit/History:** Spring Data Envers & @EntityListeners to automatically capture created_by, updated_by, and state changes.
- **API:** REST APIs.
- **Templating:** Thymeleaf.

## Core Business Rules
1. **Hierarchical Role-Based Access Control (RBAC)**
   - **USER:** Can only see and interact with their own tasks, training steps, and messages.
   - **SUPERVISOR:** Can see their own data AND the data/actions of the USERS under their specific department/team.
   - **ADMIN:** Can see and manage actions of SUPERVISORS and USERS within the company.

2. **Audit Trail (History Board)**
   - Every action (card moved, user trained, message sent) must be recorded to generate a "Timeline of Deployment."
   - Avoid manual audit logging in business logic unless specifically requested. Rely on @EntityListeners or Spring Data Envers.

## Developer Workflow & Collaboration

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

### Google account creation (web)
1. Create a Google OAuth client ID of type **Web application** in Google Cloud Console.
2. Add the web origins where NatyTraining runs to the OAuth client, including `http://localhost:5173` for local development.
3. Configure the same client ID as `PUBLIC_GOOGLE_CLIENT_ID` for the frontend and `GOOGLE_CLIENT_ID` for the backend. For production, set both in `.env.prod` and rebuild with Docker Compose. For local development, provide both variables to the frontend and backend processes (or export them in the shell before starting Docker Compose).

The backend verifies Google's ID token before creating an account. New accounts are active with the standard user role and are not linked to a company or team until an administrator assigns them. The OAuth client ID is public; do not put a client secret in the frontend.

**Backend Setup (Spring Boot):**
1. Ensure you have Java 17+ installed.
2. Configure your local database credentials in your application-dev.yml (or equivalent).
3. Run the Spring Boot application via your IDE or terminal wrapper (e.g., ./mvnw spring-boot:run).

**Mobile Setup (Flutter):**
1. Install Flutter 3.35.2 (Dart 3.9).
2. Generated sources are not committed, so run the code generator after cloning:

```bash
cd mobile
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8080 || flutter run --dart-define=API_BASE_URL=http://localhost:8080
```

**Docker Setup:**
1. Ensure Docker is installed and running on your machine.
2. Build and run the application using Docker Compose:

```bash
docker compose up --build
```
This starts the frontend, backend, database, and Flutter mobile web app.

The dev stack also loads demo data the first time migration V26 runs (set `DEMO_DATA=false` before that to skip it). Sign in with the password `demo1234` as `Marina Alves` (ADMIN), `Rafael Nunes` (SUPERVISOR) or `Lucas Ferreira` (USER); the other accounts are listed in `V26__populate_demo_data.sql`.

Open the Flutter web app at `http://localhost:8081`.
Open the Frontend web at `http://localhost:5173`.

Android/iOS builds still run outside Docker Compose; see [`mobile/README.md`](mobile/README.md).
