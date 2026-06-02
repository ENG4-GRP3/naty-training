import { component$, PropFunction, useSignal, useVisibleTask$ } from "@builder.io/qwik";
import styles from "./navbar.module.css";
import {
  IconDashboard,
  IconTarefas,
  IconEmpresas,
  IconUsuarios,
  IconLogout
} from "../Icons/NavbarIcons";

interface NavItem {
  label: string;
  icon: "dashboard" | "tarefas" | "empresas" | "checklist" | "usuarios";
  href: string;
}

const NAV_ITEMS: NavItem[] = [
  { label: "Dashboard", icon: "dashboard", href: "/dashboard" },
  { label: "Tarefas",   icon: "tarefas",   href: "/tarefas" },
  { label: "Empresas",  icon: "empresas",  href: "/empresas" },
  { label: "Usuários",  icon: "usuarios",  href: "/usuarios" },
];

export interface NavbarProps {
  isCollapsed?: boolean;
  onToggle$?: PropFunction<() => void>;
}

export const Navbar = component$<NavbarProps>(({ isCollapsed = true, onToggle$ }) => {
  const loggedUser  = useSignal("Usuário");
  const isMobile    = useSignal(false);

  useVisibleTask$(() => {
    const fromLocal   = localStorage.getItem("username");
    const fromSession = sessionStorage.getItem("username");
    if (fromLocal)        loggedUser.value = fromLocal;
    else if (fromSession) loggedUser.value = fromSession;

    // Detecta mobile e atualiza ao redimensionar
    const checkMobile = () => { isMobile.value = window.innerWidth <= 768; };
    checkMobile();
    window.addEventListener("resize", checkMobile);
    return () => window.removeEventListener("resize", checkMobile);
  });

  const navClasses = [
    styles.navbar,
    !isMobile.value && isCollapsed  ? styles.collapsed    : "",
     isMobile.value && !isCollapsed ? styles["mobile-open"] : "",
  ].filter(Boolean).join(" ");

  return (
    <nav class={navClasses}>
      <button
        class={styles["toggle-btn"]}
        onClick$={onToggle$}
        aria-label="Toggle Navigation"
      >
        <svg
          width="24" height="24" viewBox="0 0 24 24"
          fill="none" stroke="currentColor"
          stroke-width="2" stroke-linecap="round" stroke-linejoin="round"
          class={[
            styles["arrow-icon"],
            // Seta aponta para direção correta em ambos os contextos
            (!isMobile.value && isCollapsed) || (isMobile.value && !isCollapsed)
              ? styles["arrow-collapsed"]
              : "",
          ]}
        >
          <path d="M15 18l-6-6 6-6" />
        </svg>
      </button>

      {/* Logo */}
      <div class={styles["logo-area"]}>
        <img
          class={styles["logo-img"]}
          src="/images/naty-logo-white.png"
          alt="NatyApp logo"
          width="150"
          height="150"
        />
      </div>

      {/* Navigation items */}
      <ul class={styles["nav-list"]}>
        {NAV_ITEMS.map((item) => (
          <li key={item.href}>
            <a href={item.href} class={styles["nav-link"]}>
              <span class={styles["nav-icon"]}>
                {item.icon === "dashboard" && <IconDashboard />}
                {item.icon === "tarefas"   && <IconTarefas />}
                {item.icon === "empresas"  && <IconEmpresas />}
                {item.icon === "usuarios"  && <IconUsuarios />}
              </span>
              <span class={styles["nav-label"]}>{item.label}</span>
            </a>
          </li>
        ))}
      </ul>

      {/* User footer */}
      <div class={styles["user-footer"]}>
        <a href="/profile" class={styles["user-btn"]}>
          <span class={styles["user-avatar-wrapper"]}>
            <svg width="37" height="32" viewBox="0 0 37 32" fill="none" xmlns="http://www.w3.org/2000/svg">
              <circle cx="18.5" cy="16" r="16" fill="#D9D9D9" />
              <circle cx="18.5" cy="16" r="15.1" stroke="white" stroke-width="1.81" />
            </svg>
          </span>
          <span class={styles["user-name"]}>{loggedUser.value}</span>
        </a>

        <button
          class={styles["settings-btn"]}
          aria-label="Logout"
          onClick$={() => {
            localStorage.removeItem("accessToken");
            localStorage.removeItem("username");
            localStorage.removeItem("refreshToken");
            sessionStorage.removeItem("accessToken");
            sessionStorage.removeItem("username");
            sessionStorage.removeItem("refreshToken");
            window.location.href = "/";
          }}
        >
          <span class={styles["settings-circle"]} />
          <IconLogout />
        </button>
      </div>
    </nav>
  );
});