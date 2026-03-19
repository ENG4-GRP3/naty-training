# NatyTraining SaaS Platform

Welcome to the **NatyTraining** repository! NatyTraining is a SaaS Kanban-based platform used to manage and track the onboarding and deployment journey of clients (companies) for NatyApp.

## 🎯 Core Objective
Provide a visual "history board" (Kanban) to control deployment stages, track user training progress, and facilitate communication, proving what was taught to each user.

---

## 🏗 Architecture & Technology Stack

This project is built using a modern, server-rendered architectural pattern with lightweight frontend interactivity:

*   **Backend:** Java 21+, Spring Boot 3.x (Web, Data JPA, Security, Validation).
*   **Frontend:** Thymeleaf (Server-Side Rendering), HTML5, CSS3 (Bootstrap/Tailwind).
*   **Dynamic UI:** Vanilla JavaScript combined with lightweight libraries (e.g., [SortableJS](https://sortablejs.github.io/Sortable/)) for drag-and-drop Kanban functionalities. The `fetch` API is used for asynchronous calls to the backend REST endpoints to avoid full page reloads.
*   **Database:** PostgreSQL, accessed via Spring Data JPA / Hibernate.
*   **Audit Logging:** Spring Data Envers (to track a timeline/history of all actions).
*   **Build Tool:** Maven.

---

## 📜 Core Business Rules

1.  **Multi-Tenancy & Data Isolation**
    Every entity (Department, User, Kanban Board, Task) is strictly linked to a `Company`. **Never** fetch or mutate data without filtering by the currently authenticated user's `Company` or `Department` context.
2.  **Hierarchical Role-Based Access Control (RBAC)**
    *   `USER`: Sees and interacts only with their own tasks and training steps.
    *   `SUPERVISOR`: Sees their own data + actions of `USERS` under their department.
    *   `ADMIN`: Manages `SUPERVISORS` and `USERS` within the company.
    *   `OWNER`: Read-only access to view overall progress and verify completed trainings.
3.  **The Kanban Engine**
    Deployment Stages (Training, Pending, Scheduled, Canceled) are managed visually. Initial page loads use Thymeleaf. Card movements (drag-and-drop) trigger asynchronous REST API calls to silently update the database.
4.  **Audit Trail (History Board)**
    Every action (e.g., moving a card, marking a user as trained, sending a message) is recorded to generate a Timeline of Deployment. This relies heavily on `@EntityListeners` or Spring Data Envers.

---

## 🛠 Developer Guidelines

*   **Think Before Coding:** Outline architectural approaches before diving into complex business logic.
*   **Security First:** Hash passwords with `BCryptPasswordEncoder`. Protect all endpoints using `@PreAuthorize` or `SecurityFilterChain` rules based on the RBAC hierarchy.
*   **Clean Controllers & DTOs:**
    *   Keep Spring MVC Controllers thin. Delegate business logic to `@Service` classes.
    *   Never expose raw JPA Entities. Always use Data Transfer Objects (DTOs) and Mappers (e.g., MapStruct).
*   **Thymeleaf Best Practices:** Use Thymeleaf Layout Dialect or Fragments (`th:fragment`) for reusable UI components (navbars, sidebars, Kanban cards).
*   **Error Handling:** Use `@ControllerAdvice` to gracefully handle exceptions. Return user-friendly HTML error pages for standard navigation and standardized JSON errors for AJAX (`fetch`) calls.

---

## 🚀 Getting Started

### Prerequisites
*   [Java Development Kit (JDK) 21+](https://adoptium.net/)
*   [Apache Maven 3.8+](https://maven.apache.org/)
*   [PostgreSQL 15+](https://www.postgresql.org/)

### Local Setup
1.  **Clone the repository:**
    ```bash
    git clone https://github.com/ENG3-GRP3/naty-training.git
    cd naty-training
    ```

2.  **Database Configuration:**
    Create a local PostgreSQL database. Update your `src/main/resources/application.yml` (or `.properties`) with your local database credentials:
    ```yaml
    spring:
      datasource:
        url: jdbc:postgresql://localhost:5432/natytraining
        username: postgres
        password: password
    ```

3.  **Build the application:**
    ```bash
    mvn clean install
    ```

4.  **Run the application:**
    ```bash
    mvn spring-boot:run
    ```
    The application will be accessible at `http://localhost:8080`.

---

## 🤝 Collaborating

1.  **Branching Strategy:**
    *   `master` / `main`: Production-ready code.
    *   Create feature branches from the main branch using the format `feature/your-feature-name` or `fix/your-bugfix-name`.
2.  **Committing Changes:** Write clear, concise commit messages outlining *what* was changed and *why*.
3.  **Pull Requests:**
    *   Ensure all tests pass before submitting a PR.
    *   Request reviews from at least one other team member.
    *   Reference any active Jira/GitHub issue numbers in your PR description.

Happy coding! Let's build a secure, fast, and highly maintainable Kanban platform for NatyApp!
