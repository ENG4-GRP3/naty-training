# NatyTraining — Mobile

Flutter client for the NatyTraining platform, talking to the same Spring Boot
API as the Qwik frontend. Every screen reads and writes the API: Sign-in,
Dashboard, Histórico (the timeline), Treinamentos, Tarefas (the Kanban board,
or Minhas Tarefas and the quiz for a USER), Canceladas, Usuários, Filas, Perfil
and Alterar Senha.

- Package name: `training` — imports read `package:training/...`
- Application id / bundle id: `com.naty.training`
- Platforms: Android, iOS

## Architecture

MVVM, following the [Flutter architecture guide][guide]. Dependencies point
inwards only: a View knows its ViewModel, a ViewModel knows repositories, and a
repository knows services. Nothing points back out.

```
lib/
├── config/          AppConfig (compile-time env), get_it wiring, Riverpod bridge
├── routing/         Named routes + onGenerateRoute
├── domain/models/   Session, UserRole, AppException — plain app types
├── data/
│   ├── network/     Dio factory, AuthInterceptor
│   ├── services/    SessionStore + Retrofit API clients and their DTOs
│   └── repositories/  The API ViewModels are allowed to call
├── ui/
│   ├── core/        Shared theme and widgets
│   └── <feature>/   view_model/ + widgets/, one folder per feature
└── utils/           Result, Jwt
```

**Layer rules**

| Layer | May depend on | Must not |
| --- | --- | --- |
| `ui/**/widgets` | its own ViewModel, `ui/core` | import `data/**` or `dio` |
| `ui/**/view_model` | repositories, `domain`, `utils` | import Flutter widgets |
| `data/repositories` | services, `domain` | know about Riverpod |
| `data/services` | Dio, DTOs | know about `domain` — except DTO `toDomain()` |

**Why both Riverpod and get_it.** get_it owns process-lifetime singletons —
Dio, API clients, repositories — which have nothing to do with the widget tree.
Riverpod owns UI state and scoping. The two meet in
[`config/providers.dart`](lib/config/providers.dart), which is the only place
that reads from `getIt`. ViewModels depend on providers, so a test overrides a
provider and never touches the locator.

**DTO vs domain model.** `TokenDto` mirrors the wire format, including the
backend's date encoding. `Session` is what the app reasons about. The mapping
lives in `TokenDto.toDomain()`, so a change to the API contract stops at the
data layer.

## Getting started

```sh
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter run
```

Generated files (`*.freezed.dart`, `*.g.dart`) are **not** committed — run the
build_runner step after every clone, after changing any annotated class, and
after switching branches. During active work, keep it running:

```sh
dart run build_runner watch --delete-conflicting-outputs
```

### Pointing at the backend

`docker-compose up` exposes the API on `localhost:8080`, which is not reachable
from an emulator under that name. [`AppConfig`](lib/config/app_config.dart)
defaults to `10.0.2.2:8080` on Android and `localhost:8080` elsewhere. Override
it for a device on the LAN:

```sh
flutter run --dart-define=API_BASE_URL=http://192.168.0.10:8080
flutter build apk --dart-define=API_BASE_URL=https://api.example.com \
                  --dart-define=APP_ENV=prod \
                  --dart-define=GOOGLE_SERVER_CLIENT_ID=your-web-client-id.apps.googleusercontent.com
```

### Google account sign-in (Android, iOS and Web)

Create OAuth clients in the same Google Cloud project used by the backend:

- **Web application:** its client ID must match the backend `GOOGLE_CLIENT_ID`.
  Pass it to the app as `GOOGLE_SERVER_CLIENT_ID`; on Web this is also the
  browser client ID. Google uses it as the audience for the ID token that the
  backend verifies.
- **Android:** register package `com.naty.training` with the SHA-1 fingerprints
  for each signing key in use. No `google-services.json` is required.
- **iOS:** create an iOS OAuth client for the app's bundle ID and pass its ID as
  `GOOGLE_IOS_CLIENT_ID`. Add the iOS client's `REVERSED_CLIENT_ID` as a URL
  scheme under `CFBundleURLTypes` in `ios/Runner/Info.plist`.
- **Web:** add the app's origins to the Web OAuth client's authorized
  JavaScript origins. For local Flutter development with the command below,
  add `http://localhost:7357`; for the Docker-served web app, add
  `http://localhost:8081`.

Provide the same web client ID to the backend and the Flutter app. For Edge
development, start the API with the ID in its environment, then launch Flutter
with the matching compile-time define:

```powershell
$env:GOOGLE_CLIENT_ID = "your-web-client-id.apps.googleusercontent.com"
docker compose up --build backend db
```

In another terminal, from `mobile/`:

```powershell
flutter run `
  -d edge `
  --web-hostname localhost `
  --web-port 7357 `
  --dart-define=API_BASE_URL=http://localhost:8080 `
  --dart-define=GOOGLE_SERVER_CLIENT_ID=your-web-client-id.apps.googleusercontent.com
```

The ID must match `GOOGLE_SERVER_CLIENT_ID`. The first Google sign-in creates
an active account with the standard user role;
it is not associated with a company or team until an administrator assigns it.
Existing accounts with the same verified email are linked to Google instead of
duplicated. The Web app uses Google's official sign-in button; Android and iOS
use the native account selector.

Sign-in goes through the API, so an *Erro ao conectar com o servidor.* on
login means the API is not running or the app cannot reach the configured URL.

Password recovery uses the backend's `/forgotPassword` endpoints. The account
must have a registered email, and the backend must be configured with
`MAIL_USERNAME` and `MAIL_PASSWORD` for its SMTP provider. Recovery codes expire
after five minutes.

### Running the web app with Docker Compose

The Compose `mobile` service builds the Flutter web app and serves it with
Nginx at <http://localhost:8081>. The app calls the API at
`http://localhost:8080` by default, so start both services with:

```sh
docker compose up --build
```

The API origin `http://localhost:8081` is allowed by the development backend's
CORS configuration. To use a different API URL for the web build, set
`MOBILE_API_BASE_URL` when building:

```powershell
$env:MOBILE_API_BASE_URL = "https://api.example.com"
$env:GOOGLE_CLIENT_ID = "your-web-client-id.apps.googleusercontent.com"
docker compose build mobile
docker compose up backend mobile
```

The same `GOOGLE_CLIENT_ID` configures backend token verification and the
Flutter Web build. This serves the browser version only. Android and iOS builds
still run through Flutter tooling or their platform IDEs, outside Docker
Compose, with `GOOGLE_SERVER_CLIENT_ID` passed using `--dart-define`.

Sign-in goes through the API, so an *Erro ao conectar com o servidor.* on
login means the device cannot reach that URL — fix the base URL before
debugging anything else.

### Working without a backend

```sh
flutter run --dart-define=USE_MOCKS=true
```

[`AppConfig.useMocks`](lib/config/app_config.dart) swaps every repository
registered in `configureDependencies` for its `…Mock`: any username and
password sign in, and screens get canned data.

## Navigation

`/` is the login screen, unless a session was restored at launch — then the
app opens straight on `/dashboard`, with nothing underneath to go Back to. A
successful sign-in replaces the whole stack with `/dashboard`, the [`AppShell`](lib/ui/shell/widgets/app_shell.dart): one page
per `AppDestination` (Dashboard, Treinamentos, Tarefas, Usuários, Perfil) the
role may open, switched by
the [`AppNavigationBar`](lib/ui/core/ui/app_navigation_bar.dart). `/tasks`
opens the same shell on Tarefas. Whenever the session ends — **Sair**, or a
token refresh that fails — the shell sends the user back to login.

To add a tab, add a value to `AppDestination`, a page for it in
`AppShell._pageFor`, and who gets it in `AppDestination.forRole`.

## Auth pipeline

1. `AuthRepository.signIn` posts to `/auth/signin` and stores the returned pair.
2. Roles come from the JWT `roles` claim, decoded (unverified) by `utils/jwt.dart`
   — the backend's signin payload does not carry authorities.
3. `AuthInterceptor` attaches `Authorization: Bearer …` to every request on the
   authenticated client.
4. On `401` it renews the token once and replays the request. Simultaneous
   401s share one refresh; a request that was in flight when someone else
   refreshed is replayed rather than triggering a second refresh.
5. A failed refresh clears the session.

Refresh and replay both run on a **second Dio without the interceptor**
(`plainClient` in [`config/dependencies.dart`](lib/config/dependencies.dart)),
so a 401 during refresh cannot recurse.

Sessions survive restarts: `SecureSessionStore` keeps the pair in the
Keychain / Android Keystore (`flutter_secure_storage`) and is restored before
the first frame. A restored access token may have expired; the first `401`
renews it as above. An entry that can no longer be read is discarded, which
just means signing in again. Tests use `InMemorySessionStore`.

### Errors

[`mapDioException`](lib/data/network/api_error_mapper.dart) turns every failed
request into an `AppException`, and `guardApiCall` wraps a repository call so
it returns a `Result` instead of throwing. Outside sign-in, `403` is a
`ForbiddenException` (role check), and the backend's `GlobalErrorMessage`
text — written for end users, in Portuguese — becomes the exception message.

### RBAC

`UserRole` mirrors the authorities seeded by
`V4__Populate_table_permissions.sql`: `ADMIN`, `SUPERVISOR`, `COMMMON_USER`.
That third value is misspelled in the database; `UserRole.fromAuthority` accepts
both spellings so a backend fix will not break the app.

`role.canManage(other)` encodes the hierarchy, and `role.isPrivileged` is ADMIN or
SUPERVISOR. UI checks are a convenience — the server enforces access, and the
client must never be the only gate.

A USER only reaches what is theirs:

| | USER | SUPERVISOR | ADMIN |
| --- | --- | --- | --- |
| Dashboard, Treinamentos | their own tasks | every task | every task |
| Tarefas | Minhas Tarefas (quiz) | board | board |
| Canceladas | — | yes | yes |
| Usuários | — | details | details, role, queues |
| Filas | — | — | yes |
| Empresas | — | read | manage |
| Histórico | their own events | everything, company filter, PDF | same |
| Perfil | yes | yes | yes |

- **Own tasks** are decided by the server (`TaskAccessService`): `GET /task` already
  comes filtered, so Treinamentos drops its Meus/Todos switch for a USER.
- **Tabs** come from `AppDestination.forRole`. A page the role may not open isn't
  built, so it requests nothing (`/person` would be a 403).
- **Routes** for privileged pages are wrapped in
  [`PrivilegedOnly`](lib/ui/core/ui/privileged_only.dart) in `AppRouter`. Hiding a
  button isn't enough, because the web build opens any route from its URL.

## Tasks

Dashboard, Treinamentos, Tarefas and Canceladas all read one list,
[`taskListProvider`](lib/ui/tasks/view_model/task_list_view_model.dart), so a
step ticked on the board is counted on the Dashboard at once. Its commands are
optimistic: the list changes first, the request follows, and a failure puts
the task back and returns the error for a SnackBar. Writes to the same task
are sent one after another — `PUT /task/{id}` replaces the whole task, so two
racing requests could otherwise land out of order.

- **Wire format.** Steps travel as `"1::name|0::name"` in `task.step` and queues
  as `"Suporte,Analista"` in `task.department`.
  [`TaskWireFormat`](lib/data/services/api/model/task_wire_format.dart) must
  match the web's `task-modal.tsx` and the backend's `AuditService`, which
  reads the step string to label timeline events.
- **Status rules** live on the domain model, mirroring the web board: finishing
  every step trains a task, reopening a step of a trained task puts it back in
  training (`Task.withStepToggled`), and the form picks the status of a saved
  task (`TaskDraft.statusFor`).
- **Dates** are sent as zone-less local time (`LocalDateTimeConverter`), which is
  what Spring reads into a `LocalDateTime`.
- **"Meus"** compares `responsible` with the signed-in name, because
  `responsible` is still free text (assignment, below, is the real link).
- **Roles.** `currentRoleProvider` hides Adicionar / Novo and Excluir from
  `COMMMON_USER`; the server remains the gate.

### Assignment, quiz and progress (admins)

The task form assigns a task to nobody, one person (`peopleProvider`, from
`GET /person`) or a queue, and writes its quiz in
[`QuizEditor`](lib/ui/tasks/widgets/quiz_editor.dart).

- **Saving.** A new task goes out in one `POST /task` with its assignee and
  quiz. An edit sends the task's `PUT`, then `PUT /task/{id}/assignment`, then
  `PUT /task/{id}/quiz`, only for what changed. They go one after another
  through the same per-task queue as every other write (`TaskListViewModel.edit`).
- **Locked quizzes.** A quiz someone already answered comes back `locked` and
  is shown read-only.
- **Validation.** `QuizDraft.problem` checks the server's rules, with the same
  Portuguese messages, before the round trip.
- **Video.** "Adicionar Vídeo" in `QuizEditor` adds a YouTube link
  (`QuizVideoField`), sent as the quiz's `videoUrl`. Links are read by
  [`utils/youtube.dart`](lib/utils/youtube.dart), which mirrors the server's
  `YoutubeLinks`; change both together. A video needs at least one question.
- **Progress on the card.** Cards show "Fila Suporte · 2 de 5 aprovados" with a
  bar. Tapping it opens
  [`task_progress_sheet.dart`](lib/ui/tasks/widgets/task_progress_sheet.dart):
  each person, how they were reached, their status, attempts and best score.

### Minhas Tarefas and the quiz (USER role)

For `UserRole.user`, the Tarefas tab shows
[`MyTasksScreen`](lib/ui/my_tasks/widgets/my_tasks_screen.dart) instead of the
board. It lists `GET /user/me/assignments` with unfinished work first.

Opening one pushes `Routes.quiz` with the assignment id.
[`QuizViewModel`](lib/ui/quiz/view_model/quiz_view_model.dart) holds the
answers, shows one question at a time, and only sends once every question is
answered. The server grades the attempt (over 70% passes; see
`quizPasses`). A fail shows which questions were wrong and offers a retry. A
pass reloads My Tasks and the task list, since the card may have moved.

When the quiz has a video, each attempt (retries too) opens on it
(`QuizState.showingVideo`). "Responder questionário" skips it at any time, and
"Rever vídeo" goes back without losing answers. The player comes from
`quizVideoPlayerProvider` ([`quiz_video_player.dart`](lib/ui/quiz/widgets/quiz_video_player.dart)),
which widget tests override because flutter_test has no webview. It is
embedded on Android, iOS, macOS and the web. Windows and Linux desktop have no
webview (`webview_flutter` doesn't support them), so they show an "Abrir no
YouTube" button that opens the video in the browser instead.

With `USE_MOCKS=true`, signing in as `admin` or `supervisor` gives that role.
Any other username is a USER, with the assignments seeded in
`AssignmentRepositoryMock`. The mock task list isn't filtered per person.

## Users

[`usersProvider`](lib/ui/user/view_model/users_view_model.dart) loads
`GET /person`: everyone, with their account's role and their queues.
`visibleUsersProvider` applies the search (name, email or phone) and the
situation counters, which double as filters.

- **Who can do what.** Admins and supervisors add, edit and delete people in
  [`user_form_sheet.dart`](lib/ui/user/widgets/user_form_sheet.dart). Only an
  admin sees Perfil and Filas: `PersonDraft` sends `role` and `departmentIds`
  for admins only, and leaves them out otherwise, so the server keeps them. A
  USER doesn't get this tab. The server enforces all of this.
- **Validation.** `PersonDraft.problemFor` repeats the web form's checks: name,
  email and phone are always required, the password only for a new person.
- **Side effects.** Saving reloads `peopleProvider` (the task form's assignee
  list). When queues changed, it also reloads the task list, because the server
  re-syncs who those queues' tasks reach.

## Queues

[`DepartmentsScreen`](lib/ui/department/widgets/departments_screen.dart) (Filas)
opens from Usuários, for admins. It creates, renames (tap the row) and deletes
(the bin) queues over `/department`. Who is in a queue is set on each person, in
Usuários.

- **Two providers.** `departmentListProvider` is this screen's list and holds its
  commands. `departmentsProvider` is the read-only list the task and user forms
  pick from; every command reloads it.
- **Side effects.** Renaming or deleting also reloads people and tasks, because
  the server changes the tags of tasks and the members of queues.
- **Usage.** Each row shows its members and assigned tasks
  (`departmentUsageProvider`), counted from the lists already loaded. The server
  refuses to delete a queue with tasks assigned, and the row comes back with its
  message.
- **Validation.** `Department.nameProblem` repeats the server's rules. Only the
  server knows whether a name is taken.

## History

[`HistoryScreen`](lib/ui/history/widgets/history_screen.dart) opens from the
Dashboard's Histórico button. It shows `GET /history` newest first, 30 events
a page ("Carregar mais"), grouped by day.

- **Filters.** `historyFiltersProvider` holds the company and date-range
  filters, and the list reloads when they change. A USER can't list the
  companies, so they only get the date range.
- **Quiz events.** Attempts carry a "Questionário 80% · Aprovado/Reprovado"
  badge, as on the web.
- **Event keys.** Events are keyed on `id`, never `rev`: an attempt and the move
  it causes share one revision.
- **Scope.** The server already limits what each role sees.
- **PDF export.** Admins and supervisors get "Exportar PDF", disabled while the
  list is empty. It asks `GET /history/report` for everything the filters match
  (not only the pages loaded), and opens the system share sheet through
  `reportSharerProvider`
  ([`report_share.dart`](lib/ui/history/widgets/report_share.dart)), which
  widget tests override. A browser that can't share files downloads it instead;
  Linux desktop can't share files at all, and says so.
- **Binary calls.** An error to a call with `ResponseType.bytes` arrives as bytes
  too. `mapDioException` decodes it, so the server's message is kept, and the
  debug log leaves binary bodies out.

## Profile

[`profileProvider`](lib/ui/profile/view_model/profile_view_model.dart) loads
`GET /user/me` for whoever is signed in and reloads when that changes. Perfil
edits name, email and phone (`PUT /user/me`); the Dashboard greets with the
profile's first name, falling back to the login if the profile cannot load.
Renaming does not change the login (`username`), so sessions stay valid.

Alterar Senha calls `PUT /user/me/password`. A wrong current password comes
back as `400` with the server's reason ("Senha atual incorreta") — never `401`,
which `AuthInterceptor` would treat as an expired session.

## Adding a feature

1. DTOs in `data/services/api/model/` (freezed + `fromJson`).
2. A Retrofit client in `data/services/api/`, registered in
   `configureDependencies` against `authenticatedClient`.
3. A repository interface + remote implementation returning `Result<T>`.
4. A provider in `config/providers.dart`.
5. `ui/<feature>/view_model/` — a `Notifier` exposing a freezed state.
6. `ui/<feature>/widgets/` — a `ConsumerWidget` that reads state and calls
   commands. Register the route in `routing/`.

## Tests

```sh
flutter test
```

`test/support/` has the shared doubles: `FakeHttpAdapter` serves canned HTTP
responses so Dio and the generated Retrofit clients are exercised for real
without a socket, and `fakes.dart` holds repository fakes for ViewModel and
widget tests.

Mock repositories wait on `Future.delayed(latency)`. Inside `testWidgets`, awaiting
one directly never completes, because fake time only moves when the test pumps.
Read seeds such as `seedAssignments()` synchronously instead.

## Dependency pinning

Flutter 3.35.2 / Dart 3.9.0. Four constraints are deliberate and load-bearing:

- **`retrofit` is pinned to exactly `4.9.0`.** 4.9.1 added a fourth parameter to
  `ParseErrorLogger.logError` while every `retrofit_generator` 10.1.x still
  emits the three-argument call; 4.9.2 added `Parser.DartMappable`, which only
  `retrofit_generator` >= 10.2.3 can handle — and that needs `analyzer` >= 8.4.1,
  which is unreachable here because `riverpod` 3.3.2 depends on `test`, capping
  `analyzer` at 7.x on Dart 3.9. Raise the Dart SDK first, then move `retrofit`
  and `retrofit_generator` together.
- **`youtube_player_iframe` is pinned to exactly `5.2.2`.** 6.x requires
  Flutter >= 3.38 and Dart ^3.10. Raise the Flutter SDK first.
- **`share_plus` is pinned to exactly `11.1.0`.** 12.x requires AGP >= 8.12.1,
  Gradle >= 8.13 and Kotlin 2.2.0; the Android project is on 8.9.1, 8.12 and
  2.1.0. Raise those first.
- **No `riverpod_generator`.** Every version compatible with `riverpod_annotation`
  4.x requires Dart >= 3.12. Providers are written by hand, which is fully
  idiomatic Riverpod 3.
- **[`build.yaml`](build.yaml) orders freezed and json_serializable before
  retrofit_generator.** retrofit decides whether to call `.toJson()` on a request
  body by looking for that method, and freezed declares it in generated code. Run
  out of order, the client posts the DTO object itself and only works by accident.

[guide]: https://docs.flutter.dev/app-architecture
