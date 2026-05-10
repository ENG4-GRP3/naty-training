import { component$, useSignal, useVisibleTask$, $ } from "@builder.io/qwik";
import type { DocumentHead } from "@builder.io/qwik-city";
import { Navbar } from "../../../components/navbar/navbar";
import styles from "./profile.module.css";

const API_URL = "http://localhost:8080";

interface UserProfile {
  id: string;
  name: string;
  email: string;
  role: string;
  department: string;
  phone?: string;
  createdAt: string;
}

const formatDate = (raw: string | null) => {
  if (!raw) return "";
  const d = new Date(raw);
  if (isNaN(d.getTime())) return raw;
  return d.toLocaleDateString("pt-BR");
};

const getInitials = (name: string) => {
  return name
    .split(" ")
    .slice(0, 2)
    .map((n) => n[0])
    .join("")
    .toUpperCase();
};

const ROLE_COLORS: Record<string, string> = {
  Analista: "#26c281",
  Suporte: "#c9bd2f",
  Administrador: "#c0392b",
  Master: "#3b5cdc",
  Comercial: "#3498db",
};

export default component$(() => {
  const isNavbarCollapsed = useSignal(false);
  const profile = useSignal<UserProfile | null>(null);
  const isLoading = useSignal(true);
  const errorMsg = useSignal("");
  const isEditing = useSignal(false);

  const editName = useSignal("");
  const editPhone = useSignal("");

  const fetchProfile = $(async () => {
    isLoading.value = true;
    errorMsg.value = "";
    try {
      const token =
        localStorage.getItem("accessToken") ??
        sessionStorage.getItem("accessToken");
      const res = await fetch(`${API_URL}/user/me`, {
        headers: {
          "Content-Type": "application/json",
          ...(token ? { Authorization: `Bearer ${token}` } : {}),
        },
      });
      if (!res.ok) throw new Error(`Erro ${res.status}`);
      const data: UserProfile = await res.json();
      profile.value = data;
      editName.value = data.name;
      editPhone.value = data.phone ?? "";
    } catch (e: any) {
      errorMsg.value = "Erro ao carregar perfil: " + e.message;
    } finally {
      isLoading.value = false;
    }
  });

  useVisibleTask$(async () => {
    await fetchProfile();
  });

  const saveProfile = $(async () => {
    if (!profile.value) return;
    const token =
      localStorage.getItem("accessToken") ??
      sessionStorage.getItem("accessToken");
    try {
      const res = await fetch(`${API_URL}/user/${profile.value.id}`, {
        method: "PUT",
        headers: {
          "Content-Type": "application/json",
          ...(token ? { Authorization: `Bearer ${token}` } : {}),
        },
        body: JSON.stringify({
          name: editName.value,
          phone: editPhone.value,
        }),
      });
      if (!res.ok) throw new Error(`Erro ${res.status}`);
      profile.value = { ...profile.value, name: editName.value, phone: editPhone.value };
      isEditing.value = false;
    } catch (e: any) {
      errorMsg.value = "Erro ao salvar: " + e.message;
    }
  });

  const cancelEdit = $(() => {
    if (!profile.value) return;
    editName.value = profile.value.name;
    editPhone.value = profile.value.phone ?? "";
    isEditing.value = false;
  });

  const roleColor = profile.value
    ? ROLE_COLORS[profile.value.role] ?? "#718096"
    : "#718096";

  return (
    <div
      class={[
        styles.layoutWrapper,
        isNavbarCollapsed.value ? styles.collapsedLayout : "",
      ]}
    >
      <Navbar
        isCollapsed={isNavbarCollapsed.value}
        onToggle$={() =>
          (isNavbarCollapsed.value = !isNavbarCollapsed.value)
        }
      />

      <div class={styles.profileContainer}>
        <header class={styles.header}>
          <h1 class={styles.headerTitle}>Meu Perfil</h1>
        </header>

        <main class={styles.content}>
          {errorMsg.value && (
            <p class={styles.errorMsg}>{errorMsg.value}</p>
          )}

          {isLoading.value ? (
            <div class={styles.loadingState}>Carregando perfil...</div>
          ) : profile.value ? (
            <div class={styles.profileGrid}>
              {/* Avatar Card */}
              <div class={styles.avatarCard}>
                <div class={styles.avatarCircle}>
                  {getInitials(profile.value.name)}
                </div>
                <h2 class={styles.avatarName}>{profile.value.name}</h2>
                <span
                  class={styles.roleBadge}
                  style={{ background: ROLE_COLORS[profile.value.role] ?? "#718096" }}
                >
                  {profile.value.role || "—"}
                </span>
                <p class={styles.avatarDept}>{profile.value.department || "—"}</p>
                <p class={styles.avatarSince}>
                  Membro desde {formatDate(profile.value.createdAt)}
                </p>
              </div>

              {/* Info Card */}
              <div class={styles.infoCard}>
                <div class={styles.infoCardHeader}>
                  <span class={styles.infoCardTitle}>Informações</span>
                  {!isEditing.value ? (
                    <button
                      class={styles.editBtn}
                      onClick$={() => (isEditing.value = true)}
                    >
                      <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                        <path d="M11 4H4a2 2 0 0 0-2 2v14a2 2 0 0 0 2 2h14a2 2 0 0 0 2-2v-7"></path>
                        <path d="M18.5 2.5a2.121 2.121 0 0 1 3 3L12 15l-4 1 1-4 9.5-9.5z"></path>
                      </svg>
                      Editar
                    </button>
                  ) : (
                    <div class={styles.editActions}>
                      <button class={styles.saveBtn} onClick$={saveProfile}>Salvar</button>
                      <button class={styles.cancelBtn} onClick$={cancelEdit}>Cancelar</button>
                    </div>
                  )}
                </div>

                <div class={styles.infoGrid}>
                  <div class={styles.infoField}>
                    <span class={styles.fieldLabel}>Nome</span>
                    {isEditing.value ? (
                      <input
                        class={styles.fieldInput}
                        value={editName.value}
                        onInput$={(e) =>
                          (editName.value = (e.target as HTMLInputElement).value)
                        }
                      />
                    ) : (
                      <span class={styles.fieldValue}>{profile.value.name}</span>
                    )}
                  </div>

                  <div class={styles.infoField}>
                    <span class={styles.fieldLabel}>E-mail</span>
                    <span class={styles.fieldValue}>{profile.value.email}</span>
                  </div>

                  <div class={styles.infoField}>
                    <span class={styles.fieldLabel}>Telefone</span>
                    {isEditing.value ? (
                      <input
                        class={styles.fieldInput}
                        value={editPhone.value}
                        placeholder="(00) 00000-0000"
                        onInput$={(e) =>
                          (editPhone.value = (e.target as HTMLInputElement).value)
                        }
                      />
                    ) : (
                      <span class={styles.fieldValue}>
                        {profile.value.phone || "—"}
                      </span>
                    )}
                  </div>

                  <div class={styles.infoField}>
                    <span class={styles.fieldLabel}>Cargo</span>
                    <span class={styles.fieldValue}>{profile.value.role || "—"}</span>
                  </div>

                  <div class={styles.infoField}>
                    <span class={styles.fieldLabel}>Departamento</span>
                    <span class={styles.fieldValue}>{profile.value.department || "—"}</span>
                  </div>

                  <div class={styles.infoField}>
                    <span class={styles.fieldLabel}>Membro desde</span>
                    <span class={styles.fieldValue}>{formatDate(profile.value.createdAt)}</span>
                  </div>
                </div>
              </div>
            </div>
          ) : (
            !errorMsg.value && (
              <div class={styles.loadingState}>Nenhum perfil encontrado.</div>
            )
          )}
        </main>
      </div>
    </div>
  );
});

export const head: DocumentHead = {
  title: "NatyTraining - Perfil",
};