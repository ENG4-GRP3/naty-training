import { component$, useSignal, useVisibleTask$ } from "@builder.io/qwik";
import type { DocumentHead } from "@builder.io/qwik-city";
import AddCompanyModal from "../../../components/add-company-modal/add-company-modal";
import { Navbar } from "../../../components/navbar/navbar";
import styles from "./empresas.module.css";
import { ConfirmModal } from "../../../components/confirm-modal/confirm-modal";

const API_URL = "http://localhost:8080";

interface Business {
  id: string;
  name: string;
  cnpj: string;
  phone: string | null;
  address: string | null;
  email: string;
  cep: string;
  situation: "ativo" | "pendente" | "concluido" | "desativado";
  createdAt: string;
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

export const formatCNPJDisplay = (cnpj: string | undefined | null) => {
  if (!cnpj) return "";

  // Limpa tudo que não for número
  const numbers = cnpj.replace(/\D/g, "");

  // Se não tiver os 14 dígitos, retorna o valor original para evitar bugar a visualização
  if (numbers.length !== 14) return cnpj;

  // Aplica a máscara: XX.XXX.XXX/0001-XX
  return numbers.replace(/(\d{2})(\d{3})(\d{3})(\d{4})(\d{2})/, "$1.$2.$3/$4-$5");
};

export const formatPhoneDisplay = (phone: string | undefined | null) => {
  if (!phone) return "";
  
  const numbers = phone.replace(/\D/g, "");

  if (numbers.length !== 10 && numbers.length !== 11) return phone; // Retorna sem formatação

  if (numbers.length === 11) {
    return numbers.replace(/(\d{2})(\d{5})(\d{4})/, "($1) $2-$3"); // Máscara para celular: (XX) XXXXX-XXXX
  } else {
    return numbers.replace(/(\d{2})(\d{4})(\d{4})/, "($1) $2-$3"); // Máscara para fixo: (XX) XXXX-XXXX
  }
};

export default component$(() => {
  const isModalOpen = useSignal(false);
  const isNavbarCollapsed = useSignal(false);

  const deletingBusiness = useSignal<Business | null>(null);
  const isConfirmOpen = useSignal(false);

  const businesses = useSignal<Business[]>([]);
  const editingBusiness = useSignal<Business | null>(null);
  const isLoading = useSignal(true);
  const errorMsg = useSignal("");
  const search = useSignal("");
  const activeFilter = useSignal<"todas" | "ativo" | "pendente" | "desativado">("todas");

  // Busca empresas ao carregar a página
  useVisibleTask$(async () => {
    try {
      const token = localStorage.getItem("accessToken") ?? sessionStorage.getItem("accessToken");
      const response = await fetch(`${API_URL}/business`, {
        headers: {
          "Content-Type": "application/json",
          ...(token ? { Authorization: `Bearer ${token}` } : {}),
        },
      });

      if (!response.ok) throw new Error(`Erro ${response.status}`);

      businesses.value = await response.json();
    } catch (e: any) {
      errorMsg.value = "Erro ao carregar empresas: " + e.message;
    } finally {
      isLoading.value = false;
    }
  });

  // Filtra localmente por busca e situação
  const filtered = () => {
    return businesses.value.filter((b) => {
      const matchSearch =
        search.value === "" ||
        b.name?.toLowerCase().includes(search.value.toLowerCase()) ||
        b.cnpj?.includes(search.value);

      const matchFilter =
        activeFilter.value === "todas" || b.situation === activeFilter.value;

      return matchSearch && matchFilter;
    });
  };

  const countBySituation = (sit: string) =>
    businesses.value.filter((b) => b.situation === sit).length;

  return (
    <div class={[styles.layoutWrapper, isNavbarCollapsed.value ? styles.collapsedLayout : ""]}>
      <Navbar
        isCollapsed={isNavbarCollapsed.value}
        onToggle$={() => (isNavbarCollapsed.value = !isNavbarCollapsed.value)}
      />
      <div class={styles.empresasContainer}>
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
          <h1 class={styles.headerTitle}>Empresas</h1>
        </header>

        <main class={styles.content}>
          {/* KPI Cards */}
          <div class={styles.kpiCards}>
            <div class={`${styles.kpiCard} ${styles.kpiCardBlue}`}>
              <div class={styles.kpiTitle}>Total de Empresas</div>
              <div class={styles.kpiValueRow}>
                <div class={styles.kpiIconWrapper}>
                  <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                    <rect x="4" y="2" width="16" height="20" rx="2" ry="2"></rect>
                    <path d="M9 22v-4h6v4"></path>
                    <path d="M8 6h.01M16 6h.01M12 6h.01M12 10h.01M12 14h.01M16 10h.01M16 14h.01M8 10h.01M8 14h.01"></path>
                  </svg>
                </div>
                <p class={styles.kpiValue}>
                  {isLoading.value ? "..." : businesses.value.length}
                </p>
              </div>
            </div>

            <div class={`${styles.kpiCard} ${styles.kpiCardGreen}`}>
              <div class={styles.kpiTitle}>Ativas</div>
              <div class={styles.kpiValueRow}>
                <div class={styles.kpiIconWrapper}>
                  <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                    <path d="M22 11.08V12a10 10 0 1 1-5.93-9.14"></path>
                    <polyline points="22 4 12 14.01 9 11.01"></polyline>
                  </svg>
                </div>
                <p class={styles.kpiValue}>
                  {isLoading.value ? "..." : countBySituation("ativo")}
                </p>
              </div>
            </div>

            <div class={`${styles.kpiCard} ${styles.kpiCardOrange}`}>
              <div class={styles.kpiTitle}>Pendentes</div>
              <div class={styles.kpiValueRow}>
                <div class={styles.kpiIconWrapper}>
                  <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                    <rect x="3" y="4" width="18" height="18" rx="2" ry="2"></rect>
                    <line x1="16" y1="2" x2="16" y2="6"></line>
                    <line x1="8" y1="2" x2="8" y2="6"></line>
                    <line x1="3" y1="10" x2="21" y2="10"></line>
                    <line x1="12" y1="14" x2="12" y2="18"></line>
                    <line x1="10" y1="16" x2="14" y2="16"></line>
                  </svg>
                </div>
                <p class={styles.kpiValue}>
                  {isLoading.value ? "..." : countBySituation("pendente")}
                </p>
              </div>
            </div>

            <div class={`${styles.kpiCard} ${styles.kpiCardRed}`}>
              <div class={styles.kpiTitle}>Desativadas</div>
              <div class={styles.kpiValueRow}>
                <div class={styles.kpiIconWrapper}>
                  <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                    <circle cx="12" cy="12" r="10"></circle>
                    <line x1="12" y1="8" x2="12" y2="12"></line>
                    <line x1="12" y1="16" x2="12.01" y2="16"></line>
                  </svg>
                </div>
                <p class={styles.kpiValue}>
                  {isLoading.value ? "..." : countBySituation("desativado")}
                </p>
              </div>
            </div>
          </div>

          {/* Toolbar */}
          <div class={styles.toolbar}>
            <div class={styles.toolbarLeft}>
              <input
                type="text"
                class={styles.searchInput}
                placeholder="Pesquisar..."
                value={search.value}
                onInput$={(e) => (search.value = (e.target as HTMLInputElement).value)}
              />
              <button class={styles.newButton} onClick$={() => (isModalOpen.value = true)}>
                <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                  <line x1="12" y1="5" x2="12" y2="19"></line>
                  <line x1="5" y1="12" x2="19" y2="12"></line>
                </svg>
                Novo
              </button>
            </div>
            <div class={styles.toolbarRight}>
              {(["todas", "ativo", "pendente", "desativado"] as const).map((f) => (
                <button
                  key={f}
                  class={`${styles.filterPill} ${activeFilter.value === f ? styles.filterActive : ""}`}
                  style={{
                    // Aplica a cor apenas se o filtro estiver selecionado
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
            <table class={styles.companiesTable}>
              <thead class={styles.tableHeader}>
                <tr>
                  <th>EMPRESA</th>
                  <th>CNPJ</th>
                  <th>CONTATO</th>
                  <th>ENDEREÇO</th>
                  <th>SITUAÇÃO</th>
                  <th>AÇÕES</th>
                </tr>
              </thead>
              <tbody>
                {isLoading.value ? (
                  <tr>
                    <td colSpan={5} style={{ textAlign: "center", padding: "2rem" }}>
                      Carregando...
                    </td>
                  </tr>
                ) : filtered().length === 0 ? (
                  <tr>
                    <td colSpan={5} style={{ textAlign: "center", padding: "2rem" }}>
                      Nenhuma empresa encontrada.
                    </td>
                  </tr>
                ) : (
                  filtered().map((business) => (
                    <tr key={business.id}>
                      <td>
                        <div class={styles.companyCell}>
                          <div class={styles.companyLogo}>
                            <svg width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="#5edb32" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                              <rect x="4" y="2" width="16" height="20" rx="2"></rect>
                              <path d="M9 22v-4h6v4"></path>
                            </svg>
                          </div>
                          {business.name}
                        </div>
                      </td>
                      <td>{formatCNPJDisplay(business.cnpj)}</td>
                      <td>{formatPhoneDisplay(business.phone ?? "—")}<br/>{business.email ?? "Sem email"}</td>
                      <td>{business.address ?? "—"}</td>
                      <td>
                        <span class={`${styles.badge} ${styles[`badge_${business.situation}`]}`}>
                          {business.situation}
                        </span>
                      </td>
                      <td>
                        <div class={styles.actionCell}>
                          <button
                            class={styles.actionBtn}
                            onClick$={() => {
                              editingBusiness.value = business;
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
                              deletingBusiness.value = business;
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

          <AddCompanyModal
            isOpen={isModalOpen.value}
            editingBusiness={editingBusiness.value}
            onClose$={() => {
              isModalOpen.value = false;
              editingBusiness.value = null;
            }}
          />
          <ConfirmModal
            isOpen={isConfirmOpen.value}
            title="Confirmar Exclusão"
            message={`Deseja excluir a empresa "${deletingBusiness.value?.name}"? Esta ação não pode ser desfeita.`}
            onCancel$={() => {
              isConfirmOpen.value = false;
              deletingBusiness.value = null;
            }}
            onConfirm$={async () => {
              if (!deletingBusiness.value) return;
              try {
                const token = localStorage.getItem("accessToken") ?? sessionStorage.getItem("accessToken");
                const res = await fetch(`${API_URL}/business/${deletingBusiness.value.id}`, {
                  method: "DELETE",
                  headers: { ...(token ? { Authorization: `Bearer ${token}` } : {}) },
                });
                if (!res.ok) throw new Error(`Erro ${res.status}`);
                businesses.value = businesses.value.filter((b) => b.id !== deletingBusiness.value!.id);
              } catch (e: any) {
                errorMsg.value = "Erro ao deletar: " + e.message;
              } finally {
                isConfirmOpen.value = false;
                deletingBusiness.value = null;
              }
            }}
          />
        </main>
      </div>
    </div>
  );
});

export const head: DocumentHead = {
  title: "NatyTraining - Empresas",
};