import { component$, useSignal, useVisibleTask$, useContext } from "@builder.io/qwik";
import type { DocumentHead } from "@builder.io/qwik-city";
import { ConfirmModal } from "../../../components/confirm-modal/confirm-modal";
import styles from "./usuarios.module.css";
import AddUserModal from "../../../components/add-user-modal/add-user-modal";

import { NavbarContext } from "../../../context/navbar-context";
import { apiFetch, API_URL } from "../../../utils/api";
import { roleLabel } from "../../../utils/session";

import { PageLoading } from "../../../components/page-loading/page-loading";

interface User {
  id: string;
  name: string;
  email: string;
  cpf: string;
  phone: string | null;
  description: string | null;
  active: "ativo" | "pendente" | "desativado";
  createdAt: string;
  /** ADMIN, SUPERVISOR or COMMMON_USER, from the login account. */
  role: string | null;
  departments?: { id: string; name: string }[];
}

const getFilterColor = (status: string) => {
  switch (status.toLowerCase()) {
    case 'ativo': return '#5edb32';
    case 'pendente': return '#fca120';
    case 'desativado': return '#fc202b';
    case 'todas': return '#0800ff';
    default: return '#718096';
  }
};

export const formatCPFDisplay = (cpf: string | undefined | null) => {
  if (!cpf) return "";
  const numbers = cpf.replace(/\D/g, "");
  if (numbers.length !== 11) return cpf;
  return numbers.replace(/(\d{3})(\d{3})(\d{3})(\d{2})/, "$1.$2.$3-$4");
};

export const formatPhoneDisplay = (phone: string | undefined | null) => {
  if (!phone) return "";

  const numbers = phone.replace(/\D/g, "");

  if (numbers.length !== 10 && numbers.length !== 11) return phone;

  if (numbers.length === 11) {
    return numbers.replace(/(\d{2})(\d{5})(\d{4})/, "($1) $2-$3");
  } else {
    return numbers.replace(/(\d{2})(\d{4})(\d{4})/, "($1) $2-$3");
  }
};

export default component$(() => {
  const isPageLoading = useSignal(true);
  const isModalOpen = useSignal(false);
  const isNavbarCollapsed = useContext(NavbarContext);

  const deletingUser = useSignal<User | null>(null);
  const isConfirmOpen = useSignal(false);

  const users = useSignal<User[]>([]);
  const editingUser = useSignal<User | null>(null);
  const isLoading = useSignal(true);
  const errorMsg = useSignal("");
  const search = useSignal("");
  const activeFilter = useSignal<"todas" | "ativo" | "inativo">("todas");

  // Busca usuários ao carregar a página
  useVisibleTask$(async () => {
    try {
      const response = await apiFetch(`${API_URL}/person`, {
        headers: { "Content-Type": "application/json" },
      });

      if (!response.ok) throw new Error(`Erro ${response.status}`);

      users.value = await response.json();
    } catch (e: any) {
      errorMsg.value = "Erro ao carregar usuários: " + e.message;
    } finally {
      isLoading.value = false;


      //teste do loading
      //await new Promise((resolve) => setTimeout(resolve, 10000));

      isPageLoading.value = false;
    }
  });

  // Filtra localmente por busca e situação
  const filtered = () => {
    return users.value.filter((u) => {
      const matchSearch =
        search.value === "" ||
        u.name?.toLowerCase().includes(search.value.toLowerCase()) ||
        u.cpf?.includes(search.value) ||
        u.email?.toLowerCase().includes(search.value.toLowerCase());

      const matchFilter =
        activeFilter.value === "todas" || u.active === activeFilter.value;

      return matchSearch && matchFilter;
    });
  };

  const countBySituation = (sit: string) =>
    users.value.filter((u) => u.active === sit).length;

  /*
  if (isPageLoading.value) {
    return <PageLoading/>;;
  }*/

  return (
    <div class={[styles.layoutWrapper, isNavbarCollapsed.value ? styles.collapsedLayout : ""]}>
      <div class={styles.container}>

        {isPageLoading.value && <PageLoading />}

        <header class={styles.header}>
          <div
            class={styles.menuIcon}
            onClick$={() => (isNavbarCollapsed.value = !isNavbarCollapsed.value)}
          >
            <svg width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
              <line x1="3" y1="12" x2="21" y2="12"></line>
              <line x1="3" y1="6" x2="21" y2="6"></line>
              <line x1="3" y1="18" x2="21" y2="18"></line>
            </svg>
          </div>
          <h1 class={styles.headerTitle}>Usuários</h1>
        </header>

        <main class={styles.content}>
          {/* KPI Cards */}
          <div class={styles.kpiCards}>
            <div class={`${styles.kpiCard} ${styles.kpiCardBlue}`}>
              <div class={styles.kpiTitle}>Total de Usuários</div>
              <div class={styles.kpiValueRow}>
                <div class={styles.kpiIconWrapper}>
                  <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                    <circle cx="12" cy="7" r="4"></circle>
                    <path d="M20 21v-2a4 4 0 0 0-4-4H8a4 4 0 0 0-4 4v2"></path>
                  </svg>
                </div>
                <p class={styles.kpiValue}>{users.value.length}</p>
              </div>
            </div>

            <div class={`${styles.kpiCard} ${styles.kpiCardGreen}`}>
              <div class={styles.kpiTitle}>Ativos</div>
              <div class={styles.kpiValueRow}>
                <div class={styles.kpiIconWrapper}>
                  <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                    <path d="M22 11.08V12a10 10 0 1 1-5.93-9.14"></path>
                    <polyline points="22 4 12 14.01 9 11.01"></polyline>
                  </svg>
                </div>
                <p class={styles.kpiValue}>{countBySituation("ativo")}</p>
              </div>
            </div>

            <div class={`${styles.kpiCard} ${styles.kpiCardRed}`}>
              <div class={styles.kpiTitle}>Inativos</div>
              <div class={styles.kpiValueRow}>
                <div class={styles.kpiIconWrapper}>
                  <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                    <circle cx="12" cy="12" r="10"></circle>
                    <line x1="12" y1="8" x2="12" y2="12"></line>
                    <line x1="12" y1="16" x2="12.01" y2="16"></line>
                  </svg>
                </div>
                <p class={styles.kpiValue}>{countBySituation("desativado")}</p>
              </div>
            </div>
          </div>

          {/* Toolbar */}
          <div class={styles.toolbar}>
            <div class={styles.toolbarLeft}>
              <input
                type="text"
                class={styles.searchInput}
                placeholder="Pesquisar por nome"
                value={search.value}
                onInput$={(e) => (search.value = (e.target as HTMLInputElement).value)}
              />
              <button class={styles.newButton} onClick$={() => {
                editingUser.value = null;
                isModalOpen.value = true;
              }}>
                <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                  <line x1="12" y1="5" x2="12" y2="19"></line>
                  <line x1="5" y1="12" x2="19" y2="12"></line>
                </svg>
                Novo
              </button>
            </div>
            <div class={styles.toolbarRight}>
              {(["todas", "ativo", "inativo"] as const).map((f) => (
                <button
                  key={f}
                  class={`${styles.filterPill} ${activeFilter.value === f ? styles.filterActive : ""}`}
                  style={{
                    borderColor: activeFilter.value === f ? getFilterColor(f) : 'transparent',
                    color: activeFilter.value === f ? getFilterColor(f) : '#718096',
                    backgroundColor: activeFilter.value === f ? `${getFilterColor(f)}1A` : 'transparent'
                  }}
                  onClick$={() => (activeFilter.value = f)}
                >
                  {f.charAt(0).toUpperCase() + f.slice(1)}
                </button>
              ))}
            </div>
          </div>

          {/* Erro */}
          {errorMsg.value && (
            <p style={{ color: "red", padding: "1rem" }}>{errorMsg.value}</p>
          )}

          {/* Tabela */}
          <div class={styles.tableContainer}>
            <table class={styles.dataTable}>
              <thead>
                <tr>
                  <th>USUÁRIO</th>
                  <th>CONTATO</th>
                  <th>PERFIL / FILAS</th>
                  <th>SITUAÇÃO</th>
                  <th>AÇÕES</th>
                </tr>
              </thead>
              <tbody>
                {filtered().length === 0 ? (
                  <tr>
                    <td colSpan={6} style={{ textAlign: "center", padding: "2rem" }}>
                      Nenhum usuário encontrado.
                    </td>
                  </tr>
                ) : (
                  filtered().map((user) => (
                    <tr key={user.id}>
                      <td>
                        <div class={styles.cellWithIcon}>
                          <div class={styles.circleIcon}>
                            <svg width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="#3b5cdc" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                              <circle cx="12" cy="7" r="4"></circle>
                              <path d="M20 21v-2a4 4 0 0 0-4-4H8a4 4 0 0 0-4 4v2"></path>
                            </svg>
                          </div>
                          {user.name}
                        </div>
                      </td>
                      <td>{formatPhoneDisplay(user.phone ?? "Sem telefone")}<br />{user.email ?? "Sem email"}</td>
                      <td>
                        <div class={styles.roleCell}>
                          <span>{roleLabel(user.role)}</span>
                          {(user.departments ?? []).length > 0 && (
                            <div class={styles.queueTags}>
                              {[...(user.departments ?? [])]
                                .sort((a, b) => a.name.localeCompare(b.name))
                                .map((queue) => (
                                  <span key={queue.id} class={styles.queueTag}>{queue.name}</span>
                                ))}
                            </div>
                          )}
                        </div>
                      </td>
                      <td>
                        <span class={`${styles.badge} ${styles[`badge_${user.active}`]}`}>
                          {user.active}
                        </span>
                      </td>
                      <td>
                        <div class={styles.actionCell}>
                          <button
                            class={styles.actionBtn}
                            onClick$={() => {
                              editingUser.value = user;
                              isModalOpen.value = true;
                            }}
                          >
                            <svg
                              class={`${styles.actionIcon} ${styles.edit}`}
                              width="18" height="18" viewBox="0 0 24 24"
                              fill="none" stroke="currentColor" stroke-width="2"
                              stroke-linecap="round" stroke-linejoin="round"
                            >
                              <path d="M11 4H4a2 2 0 0 0-2 2v14a2 2 0 0 0 2 2h14a2 2 0 0 0 2-2v-7"></path>
                              <path d="M18.5 2.5a2.121 2.121 0 0 1 3 3L12 15l-4 1 1-4 9.5-9.5z"></path>
                            </svg>
                          </button>
                          <button
                            class={styles.actionBtn}
                            onClick$={() => {
                              deletingUser.value = user;
                              isConfirmOpen.value = true;
                            }}
                          >
                            <svg
                              class={`${styles.actionIcon} ${styles.delete}`}
                              width="18" height="18" viewBox="0 0 24 24"
                              fill="none" stroke="currentColor" stroke-width="2"
                              stroke-linecap="round" stroke-linejoin="round"
                            >
                              <polyline points="3 6 5 6 21 6"></polyline>
                              <path d="M19 6v14a2 2 0 0 1-2 2H7a2 2 0 0 1-2-2V6m3 0V4a2 2 0 0 1 2-2h4a2 2 0 0 1 2 2v2"></path>
                              <line x1="10" y1="11" x2="10" y2="17"></line>
                              <line x1="14" y1="11" x2="14" y2="17"></line>
                            </svg>
                          </button>
                        </div>
                      </td>
                    </tr>
                  ))
                )}
              </tbody>
            </table>
          </div>

          <AddUserModal
            isOpen={isModalOpen.value}
            onClose$={() => (isModalOpen.value = false)}
            editingUser={editingUser.value as any}
          />

          <ConfirmModal
            isOpen={isConfirmOpen.value}
            title="Confirmar Exclusão"
            message={`Deseja excluir o usuário "${deletingUser.value?.name}"? Esta ação não pode ser desfeita.`}
            onCancel$={() => {
              isConfirmOpen.value = false;
              deletingUser.value = null;
            }}
            onConfirm$={async () => {
              if (!deletingUser.value) return;
              try {
                const res = await apiFetch(`${API_URL}/person/${deletingUser.value.id}`, {
                  method: "DELETE",
                });
                if (!res.ok) throw new Error(`Erro ${res.status}`);
                users.value = users.value.filter((u) => u.id !== deletingUser.value!.id);
              } catch (e: any) {
                errorMsg.value = "Erro ao deletar: " + e.message;
              } finally {
                isConfirmOpen.value = false;
                deletingUser.value = null;
              }
            }}
          />
        </main>
      </div>
    </div>
  );
});

export const head: DocumentHead = {
  title: "NatyTraining - Usuários",
};