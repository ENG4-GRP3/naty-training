import { component$, useSignal, useVisibleTask$, useContext } from "@builder.io/qwik";
import type { DocumentHead } from "@builder.io/qwik-city";
// import { Navbar } from "../../../components/navbar/navbar";
import styles from "./profile.module.css";

import { NavbarContext } from "../../../context/navbar-context";
import { apiFetch } from "../../../utils/api";

// 1. INTERFACE: O molde exato que o Backend vai te devolver no futuro
interface User {
  id: string;
  name: string;
  email: string;
  cpf: string;
  phone: string | null;
  description: string | null;
  active: "ativo" | "pendente" | "desativado";
  createdAt: string;
}

// 3. UTILITÁRIOS (Formatações visuais)
export const formatCPFDisplay = (cpf?: string | null) => {
  if (!cpf) return "Não informado";
  const num = cpf.replace(/\D/g, "");
  return num.length === 11 ? num.replace(/(\d{3})(\d{3})(\d{3})(\d{2})/, "$1.$2.$3-$4") : cpf;
};

export const formatPhoneDisplay = (phone?: string | null) => {
  if (!phone) return "Não informado";
  const num = phone.replace(/\D/g, "");
  if (num.length === 11) return num.replace(/(\d{2})(\d{5})(\d{4})/, "($1) $2-$3");
  if (num.length === 10) return num.replace(/(\d{2})(\d{4})(\d{4})/, "($1) $2-$3");
  return phone;
};

const getInitials = (name: string) =>
  name ? name.split(" ").slice(0, 2).map((n) => n[0]).join("").toUpperCase() : "?";

// 4. COMPONENTE PRINCIPAL
export default component$(() => {
  const isNavbarCollapsed = useContext(NavbarContext);

  const profileUser = useSignal<User | null>(null);
  const isLoading = useSignal(true);

  // ====================================================================
  // INTEGRAÇÃO COM BACKEND
  // ====================================================================
  useVisibleTask$(async () => {
    // 1. Exibe o nome imediatamente do sessionStorage
    const cachedName = sessionStorage.getItem("username");
    if (cachedName) {
      profileUser.value = { name: cachedName } as User;
    }

    // 2. Checa o token antes do try
    const token = localStorage.getItem("accessToken") ?? sessionStorage.getItem("accessToken");
    if (!token) {
      isLoading.value = false;
      return;
    }

    // 3. Promise de timeout manual (mais confiável que AbortSignal no Qwik)
    const fetchTimeout = new Promise<null>((resolve) =>
      setTimeout(() => resolve(null), 4000)
    );

    // 4. Tenta buscar do backend (apiFetch renova o token se expirar)
    try {
      const result = await Promise.race([
        apiFetch("/user/me"),
        fetchTimeout,
      ]);

      if (result && result instanceof Response && result.ok) {
        profileUser.value = await result.json();
      }
    } catch (error) {
      console.error("Erro ao buscar perfil:", error);
    } finally {
      isLoading.value = false;
    }
  });
  // ====================================================================

  return (
    <div class={[styles.layoutWrapper, isNavbarCollapsed.value ? styles.collapsedLayout : ""]}>

      <div class={styles.profileContainer}>
        <header class={styles.mobileHeader}>
          <button
            class={styles.menuIcon}
            type="button"
            aria-label="Abrir menu"
            onClick$={() => (isNavbarCollapsed.value = !isNavbarCollapsed.value)}
          >
            <svg width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
              <line x1="3" y1="12" x2="21" y2="12" />
              <line x1="3" y1="6" x2="21" y2="6" />
              <line x1="3" y1="18" x2="21" y2="18" />
            </svg>
          </button>
          <h1 class={styles.mobileTitle}>Meu Perfil</h1>
        </header>

        {isLoading.value ? (
          <div style={{ padding: "40px", textAlign: "center" }}>Carregando seus dados...</div>
        ) : profileUser.value ? (
          <div class={styles.card}>

            {/* COLUNA ESQUERDA */}
            <div class={styles.leftColumn}>
              <div class={styles.avatar}>{getInitials(profileUser.value.name)}</div>

              <div class={styles.sectionTitle}>Cargo / Função</div>
              <div class={styles.workBlock}>
                <div class={styles.workTitle}>
                  {profileUser.value.description || "Usuário do Sistema"}
                  <span class={styles.badge}>Admin</span>
                </div>
                <div class={styles.workDesc}>CPF: {formatCPFDisplay(profileUser.value.cpf)}</div>
              </div>

              <div class={styles.sectionTitle} style={{ marginTop: "20px" }}>
                Status da Conta
              </div>
              <div
                class={styles.workDesc}
                style={{
                  textTransform: "capitalize",
                  color: profileUser.value.active === "ativo" ? "#27ae60" : "#e74c3c",
                  fontWeight: "600",
                }}
              >
                ● {profileUser.value.active ?? "Nenhuma situação"}
              </div>
            </div>

            {/* COLUNA DIREITA */}
            <div class={styles.rightColumn}>
              <div class={styles.header}>
                <div class={styles.nameRow}>
                  <h1 class={styles.name}>{profileUser.value.name}</h1>
                  <span class={styles.location}>📍 Brasil</span>
                </div>
                <p class={styles.role}>{profileUser.value.email ?? "Sem email"}</p>

                <div class={styles.actions}>
                  <button class={styles.btnPrimary}>Editar Perfil</button>
                  <button class={styles.btnSecondary}>Configurações</button>
                </div>
              </div>

              <div class={styles.tabs}>
                <div class={`${styles.tab} ${styles.tabActive}`}>Visão Geral</div>
              </div>

              <div class={styles.sectionTitle}>Contatos</div>
              <div class={styles.infoGrid}>
                <div class={styles.infoRow}>
                  <span class={styles.infoLabel}>Telefone:</span>
                  <span class={styles.infoValue}>
                    {formatPhoneDisplay(profileUser.value.phone)}
                  </span>
                </div>
                <div class={styles.infoRow}>
                  <span class={styles.infoLabel}>E-mail:</span>
                  <span class={styles.infoValue}>{profileUser.value.email ?? "Sem email"}</span>
                </div>
              </div>

              <div class={styles.sectionTitle} style={{ marginTop: "30px" }}>
                Informações da Conta
              </div>
              <div class={styles.infoGrid}>
                <div class={styles.infoRow}>
                  <span class={styles.infoLabel}>ID da Conta:</span>
                  <span class={`${styles.infoValue} ${styles.infoValueDark}`}>
                    #{profileUser.value.id?.substring(0, 8) ?? "Não localizado"}
                  </span>
                </div>
                <div class={styles.infoRow}>
                  <span class={styles.infoLabel}>Data de Cadastro:</span>
                  <span class={`${styles.infoValue} ${styles.infoValueDark}`}>
                    {profileUser.value.createdAt
                      ? new Date(profileUser.value.createdAt).toLocaleDateString("pt-BR")
                      : "Não localizado"}
                  </span>
                </div>
              </div>
            </div>
          </div>
        ) : (
          <div style={{ padding: "40px", textAlign: "center", color: "#e74c3c" }}>
            Nenhum perfil encontrado.
          </div>
        )}
      </div>
    </div>
  );
});

export const head: DocumentHead = {
  title: "Meu Perfil",
};
