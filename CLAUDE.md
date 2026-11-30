# NatyTraining Project Rules

You are a Senior Full-Stack React Developer and Software Architect working on **NatyTraining**, a SaaS Kanban-based platform.

## Project Overview
NatyTraining manages and tracks the onboarding and deployment journey of clients into companies.
- **Core Objective:** Provide a visual "history board" (Kanban) to control deployment stages, track user training progress, and facilitate communication, proving what was taught to each user.
- **Key Deliverables:** Company/Department management, dynamic Kanban boards, action history/timeline (audit trail), and progress tracking (percentage of completion).

## Repository Layout
- `frontend/` — Qwik City web app (SSR), React islands with MUI. The shared API client is `src/utils/api.ts`.
- `server/training/` — Spring Boot REST API (package `com.naty.training`), PostgreSQL, Flyway migrations in `src/main/resources/db/migration/`.
- `mobile/` — Flutter client (Android, iOS, and a web build). Its `README.md` is the reference for its architecture, auth pipeline and dependency pins.
- `docker-compose.yml` — dev stack: frontend `:5173`, backend `:8080` (debugger `:5005`), mobile web `:8081`, Postgres `:5433`.
- `docker-compose.prod.yml` + `DEPLOYMENT.md` — production behind host nginx (`/naty/` and `/naty/api/`).

## Core Architecture & Business Rules

ALWAYS adhere to these constraints when writing code, designing database schemas, or creating APIs:

### 1. Hierarchical Role-Based Access Control (RBAC)
Enforce strict visibility and interaction rules based on these roles:
- **USER:** Can only see and interact with their own tasks, training steps, and messages.
- **SUPERVISOR:** Can see their own data AND the data/actions of the `USERS` under their specific department/team.
- **ADMIN:** Can see and manage actions of `SUPERVISORS` and `USERS` within the company.
*(Always implement role checks in both the frontend UI and the backend controllers/services).*

- Authorities as stored (seeded by `V4__Populate_table_permissions.sql`) are `ADMIN`, `SUPERVISOR` and `COMMMON_USER`. The third is misspelled in the database and is what "USER" means above. Code that reads roles must accept both spellings, so that fixing the seed later doesn't break clients.
- The server is the gate. UI checks are a convenience only. Reject a role violation by throwing `ForbiddenException`, which maps to 403.
- On the backend, read roles through `security/Roles.java` (`isAdmin`, `isPrivileged`, `isCommonUser`, `normalize`), and gate a service method with `CurrentUserService.requireAdmin()` or `requirePrivileged()` (ADMIN or SUPERVISOR). On the web, `src/utils/session.ts` reads the JWT `roles` claim; on mobile, use `currentRoleProvider`.
- **What a USER reaches.** Their own tasks only: the ones assigned to them (directly or through a queue), and the ones whose `responsible` is their login name. `TaskAccessService` holds that rule for `/task` and the timeline, so don't repeat it elsewhere.
  - `GET /task` and `/task/filter/{id}` are filtered; `GET` and `PUT /task/{id}` on someone else's task are a 403. Only ADMIN/SUPERVISOR create and delete tasks.
  - `/person` and `/business` are ADMIN/SUPERVISOR only, reads included. A USER's own profile is `/user/me`.
  - On mobile a USER has no Usuários tab and no Empresas, Canceladas or Filas. Wrap any other privileged route in `PrivilegedOnly`: the web build opens routes straight from the URL.
- New accounts are `COMMMON_USER` unless the request asks for another role. Only an ADMIN may hand out ADMIN/SUPERVISOR, change someone's role, or change their queues (`role` and `departmentIds` on `/person`).

### 2. The Kanban Engine
- Manages "Deployment Stages" (e.g., Training, Pending, Scheduled, Canceled).
- **Architecture:** Initial page loads are rendered by Qwik SSR. The Spring backend is REST-only (there is no Thymeleaf). Card movements (drag-and-drop) MUST trigger asynchronous REST API calls to update the database silently without reloading the page. Ensure optimistic UI updates are handled gracefully in both clients: the web board, and mobile's `taskListProvider`, which rolls back on failure.
- `PUT /task/{id}` replaces the whole task. Always send the full object, and send writes to the same task one after another, never in parallel. A task's assignee and quiz are **not** part of that object: `PUT` leaves them alone, so the existing full-object writes can't wipe them (see section 7).
- **Task wire format (shared contract).** Steps travel as `"1::name|0::name"` in `task.step`, and queues as `"Suporte,Analista"` in `task.department`. Three implementations must change together:
  `frontend/src/components/task-modal/task-modal.tsx`, `mobile/lib/data/services/api/model/task_wire_format.dart`, and `server/.../services/AuditService.java`, which parses the step string to label timeline events. `DepartmentService` also reads and rewrites the queue string, when a queue is renamed.

### 3. Audit Trail (History Board)
- **Requirement:** Every action (card moved, user trained, message sent) must be recorded to generate a "Timeline of Deployment."
- **Implementation:** Rely on `@EntityListeners` or Spring Data Envers to automatically capture `created_by`, `updated_by`, and historical state changes in the backend. Avoid manual audit logging in business logic unless specifically requested. Ensure the frontend is capable of fetching and visualizing this timeline.
- **How it works today:** Hibernate Envers. `Task` and `QuizAttempt` are `@Audited`, and `AuditRevisionListener` stamps each revision with the acting username (`AuditRevisionEntity`). `AuditService` diffs consecutive task revisions into readable events (including `ASSIGNED`), adds one `QUIZ_PASSED`/`QUIZ_FAILED` event per attempt, and scopes them by role: ADMIN/SUPERVISOR see everything; a USER sees their own attempts and the tasks assigned to them. The timeline is served by `GET /history` (`businessId`, `from`, `to`, `page`, `size`).
- **Company filter.** Diff all of a task's revisions first, then filter the events by the company each had at that moment (`AuditService.toEvents`). A task can change company, so filtering the revisions would report the move as a creation.
- **Time zone.** Event times and the `from`/`to` days are in `app.time-zone` (`APP_TIME_ZONE`, default `America/Sao_Paulo`), because the containers run in UTC and both clients show the times as sent.
- **PDF report.** `GET /history/report` (`businessId`, `from`, `to`) is the whole timeline as a PDF, oldest first, for internal management. ADMIN/SUPERVISOR only, at most 5,000 events (400 above that).
  - `services/report/`: `AuditReportService` gates and gathers, `AuditReportPdf` draws with OpenPDF and embedded Liberation Sans. Don't use iText (AGPL).
  - It is mobile-only: "Exportar PDF" on the Histórico screen, through the system share sheet. Exports are not recorded.
  - A new `AuditAction` needs a label in `AuditReportPdf.actionLabel`. If a new entity reaches the timeline, update its coverage note.
- Key timeline events on their `id` (e.g. `task:<rev>:<taskId>`, `quiz:<attemptId>`), not `rev`: an attempt and the status change it causes share one revision.
- To put another entity on the timeline, annotate it `@Audited` and create its `_aud` table in a new migration, following `V15__create_envers_audit_tables.sql`.

### 4. Login Account vs. Person
There are two user tables, and the class names are easy to mix up:
- `models/Users` → table `users`. This is the **login account** (`UserDetails`): `user_name`, PBKDF2 password, `enabled`, permissions.
- `models/User` → table `person`. This is the **profile**: name, email, phone, and `active` (`ativo`/`inativo`). It is managed by `UserController` at `/person`.
- Since `V20__link_users_to_person.sql`, every account has exactly one person (`users.id_person` is NOT NULL, unique, and has an FK).
- Login reads password and `enabled` from `users` only. `person.password` is dead and always NULL, so never write a password there.
- `UserService` keeps `person.active` and `users.enabled` in sync, deletes the account together with its person, and normalizes the web's `desativado` to `inativo`.
- The login name is set from the person's name when the user is created. Renaming the person later (e.g. via `/user/me`) does not change the login.
- To find out who is calling, use `CurrentUserService` (`account()`, `person(account)`, `highestRole(...)`). Don't read `SecurityContextHolder` directly in services.
- `/user/me` (`MeController` / `MeService`) lets any authenticated user read and edit their own profile and change their password.

### 5. API Error Contract
- Errors are returned as `GlobalErrorMessage` JSON. Its `message` is written for end users, **in Portuguese**, and both clients show it as-is.
- Status mapping lives in `GlobalExceptionHandler`:
  - `BusinessException` → 400
  - `*NotFoundException` → 404
  - `ForbiddenException` → 403
  - `ConflictException`, `DataIntegrityViolationException` and optimistic-lock failures → 409
- **401 means only "missing or expired token".** Both clients react to a 401 by refreshing the token and replaying the request. Never return 401 for a business failure; for example, a wrong current password is a 400.

### 6. Database Migrations
- Flyway owns the schema (`ddl-auto: none`). Change it only by adding `V<next>__description.sql` with the next free number.
- Never edit a migration that has already been applied.
- **Demo data.** `V26__populate_demo_data.sql` fills the board, quizzes and timeline only when `DEMO_DATA=true` (the dev compose's default). Elsewhere it is recorded as applied and does nothing, because its accounts share a published password. Never make it unconditional.

### 7. Quizzes and Assignments
Tables from `V23__create_quiz_and_assignments.sql` (plus `task.quiz_video_url` from `V25`). Services: `AssignmentService` and `QuizService`.
- **Queues.** People belong to queues (`department`) through `person_department`. Admins set them with `departmentIds` on `/person` from either client's Usuários form.
  - `/department` (`DepartmentService`): anyone signed in reads; only an ADMIN creates, renames or deletes. Names are unique in any case, at most 100 characters, and have no comma, which would split the tags.
  - Renaming rewrites the old name in every task's tags (`task.department`), in one transaction and through the entities, so each changed task gets a timeline event. `assignee_name` is left alone.
  - Deleting is a 409 while any task is assigned to the queue, whatever its status. Otherwise its members leave it, and tasks tagged with it keep the tag.
- **Assignee.** A task is assigned to nobody, one person (`USER`), or a queue (`QUEUE`). This is stored on `task` (`assignee_type`, `id_assignee_person`, `id_assignee_department`, plus `assignee_name` so the timeline keeps the name).
- **Progress rows.** Each person a task reaches gets one `task_assignment` row: `pendente` → `em andamento` → `concluido`, with `attempts` and `best_score`. The rows follow the assignee:
  - Reassigning, or someone joining or leaving a queue (auto-sync), adds and removes rows.
  - A row whose person already passed is never removed, because it is the proof they were trained.
  - Only active members of a queue are reached.
- **Pass rule.** A person passes when they score strictly over 70% (`QuizService.PASS_PERCENT`). 7/10 fails; 3/4 passes. Retakes are unlimited until they pass; after that, another attempt is a 409.
  - Grading happens only on the server. The person answering never receives the `correct` flags.
- **Automatic Kanban moves.** These apply only to tasks with a quiz:
  - The first attempt moves a `pendente`/`agendado` task to `em treinamento`.
  - When everyone it reaches has passed, the task moves to `concluido`.
  - A cancelled or finished task is never moved, and nothing moves a task back.
- **Locking.** Once anyone has attempted the quiz, it can't change (409). This keeps the stored answers (`quiz_attempt_answer`) meaningful.
- **Video.** A quiz can have one YouTube video, shown before the questions ("Adicionar Vídeo" in the mobile quiz editor).
  - Stored on `task.quiz_video_url` as the canonical `https://www.youtube.com/watch?v=<id>`, and sent as `videoUrl` in `QuizRequest`, `QuizResponse` and `AssignmentQuizResponse`. `PUT /task/{id}` leaves it alone.
  - Links are read by `services/YoutubeLinks.java` and `mobile/lib/utils/youtube.dart`, which must accept the same forms; their tests share the same cases.
  - A video needs at least one question, and removing the quiz removes it. It locks with the quiz.
  - Watching is optional: each attempt opens on the video, and "Responder questionário" skips it. Adding, changing or removing it is a timeline event (`AuditService.videoChange`).
- **Endpoints:**
  - `POST /task` takes optional `assignee` and `quiz`, applied in the same transaction (ADMIN only).
  - `GET/PUT /task/{id}/quiz`: GET is ADMIN/SUPERVISOR, PUT is ADMIN only.
  - `PUT /task/{id}/assignment`: ADMIN only.
  - `GET /task/{id}/assignments`: per-person progress, ADMIN/SUPERVISOR.
  - `GET /user/me/assignments`, `GET /user/me/assignments/{id}/quiz` and `POST /user/me/assignments/{id}/attempts`: the caller's own assignments only; anyone else's is a 403.
  - `TaskResponse` carries `assignee`, `quizQuestionCount` and `progress`.
- **Clients:**
  - Admins author quizzes, assign tasks and watch progress on mobile (task form, board card, progress sheet).
  - Admins manage the queues themselves on mobile: the Filas screen, opened from Usuários.
  - A mobile USER's Tarefas tab is Minhas Tarefas, which opens the quiz.
  - Both clients set roles and queues on their Usuários screens (admins only), and both show quiz events on the timeline. The web shows them on the Dashboard; mobile shows them on the Histórico screen, opened from the Dashboard. A web interface for USERs is deferred.

## Tech Stack Context
- **Frontend:** Qwik + Qwik City (SSR), React via `@builder.io/qwik-react` with MUI, Vite, TypeScript.
- **Mobile (`mobile/`):** Flutter 3.35.2 / Dart 3.9, MVVM, Riverpod + get_it, Dio + Retrofit, freezed.
  Generated sources are gitignored, so run `dart run build_runner build --delete-conflicting-outputs`
  after touching any annotated class. See `mobile/README.md` for the layer rules and the "Adding a feature" steps.
  The version pins it documents (exact `retrofit 4.9.0`, no `riverpod_generator`, `build.yaml` ordering) are load-bearing; read that section before bumping dependencies.
  Each feature keeps its own `ui/<feature>/view_model/` (a Riverpod `Notifier` that reads repositories through `config/providers.dart`). Widgets hold no domain data and never import `data/`.
  `--dart-define=USE_MOCKS=true` runs the app without a backend.
- **Backend:** Java 21, Spring Boot 3.5, Spring Security + JWT (`java-jwt`), Spring Data JPA, Hibernate Envers, Flyway, PostgreSQL 16, springdoc (Swagger UI at `/swagger-ui`).

## Before Pushing
CI (`.github/workflows/ci.yml`) runs on PRs to `develop`/`master`. Run the same checks locally:
- **Backend:** `cd server/training && ./mvnw test`
- **Frontend:** `cd frontend && npm run lint && npm run build`
- **Mobile:** `cd mobile && dart format lib test && flutter analyze && flutter test`. CI fails on unformatted code and on any analyzer warning, including deprecations: use `withValues(alpha:)` rather than `withOpacity`, and `initialValue:` rather than `value:` on form fields.

Commits follow Conventional Commits (`feat:`, `fix:`, `refactor:`, `chore:`, `docs:`, `style:`).

## Known Gaps (update this list when one is fixed)
- **Server-side RBAC is still partial.** A USER is kept to their own data on `/task`, `/person`, `/business`, the quiz and assignment endpoints and the timeline, but `/step` (which no client calls) still only requires a valid token.
  - SUPERVISOR scoping by department is not implemented; supervisors see everything. They can also edit and delete any account through `/person`, an ADMIN's included (password too), and write to `/business`, which mobile reserves for admins.
  - A USER may `PUT` any field of their own task, its status included, so the API lets them finish a task without passing its quiz. No mobile screen does that, and their `task_assignment` row stays unpassed.
- **`task.responsible` is still free text.** Tasks reach people through their assignee, but the mobile "Meus" filters still compare `responsible` with the signed-in name.
- **The web can't manage queues.** Its task form offers a hard-coded list (`DEFAULT_FILAS`) rather than `GET /department`, so it misses new queues and still offers renamed or deleted ones. "Cadastro de FILAS" there only tags the task; it creates no queue.
- **Only `Task` and `QuizAttempt` are audited.** Steps, messages, person changes, queues and `task_assignment` rows are not on the timeline. That includes the rows queue auto-sync adds. A queue rename shows only through the tasks it changes.
- **No optimistic locking on `Task`.** A stale full-object `PUT` from an open board can overwrite a status that a quiz pass just set, or bring back a queue's old name.
- **No web interface for the USER role.** Quiz answering is mobile-only for now. The web menu still offers a USER Empresas and Usuários, and buttons to create and delete tasks, which the server answers with a 403.
- **The audit report PDF can't be exported from the web**, and who exported it is not recorded. If one save changes several fields, the timeline and the report name only the first.
- **Watching the quiz video is neither enforced nor recorded.** The player can be skipped, and nothing proves the video was seen. The player has no fullscreen mode yet (that needs `YoutubePlayerScaffold` around the whole quiz page). It is embedded on Android, iOS, macOS and web; Windows/Linux desktop builds only link out to YouTube, since `webview_flutter` has no implementation there.
