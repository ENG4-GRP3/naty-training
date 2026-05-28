import { component$, useSignal, useVisibleTask$, useComputed$, $ } from "@builder.io/qwik";
import type { DocumentHead } from "@builder.io/qwik-city";
import AddCompanyModal from "../../../components/add-company-modal/add-company-modal";
import { Navbar } from "../../../components/navbar/navbar";
import { ConfirmModal } from "../../../components/confirm-modal/confirm-modal";
import styles from "./empresas.module.css";
import { EmpresaKpiIcon } from "../../../components/Icons/EmpresaKpiIcon";
import { formatCNPJ, formatPhone } from "../../../utils/formatters";
import { getStatusColor } from "../../../utils/status"; // reutiliza o utilitário do dashboard
import { EMPRESA_KPI_CONFIG, FILTER_OPTIONS } from "../../../utils/empresaConfig";
import type { Business } from "../../../utils/types";
import type { FilterOption } from "../../../utils/empresaConfig";

const API_URL = "http://localhost:8080";

/** Capitaliza a primeira letra de uma string */
const capitalize = (s: string) => s.charAt(0).toUpperCase() + s.slice(1);

export default component$(() => {
  const isModalOpen        = useSignal(false);
  const isNavbarCollapsed  = useSignal(false);
  const isConfirmOpen      = useSignal(false);
  const businesses         = useSignal<Business[]>([]);
  const editingBusiness    = useSignal<Business | null>(null);
  const deletingBusiness   = useSignal<Business | null>(null);
  const isLoading          = useSignal(true);
  const errorMsg           = useSignal("");
  const search             = useSignal("");
  const activeFilter       = useSignal<FilterOption>("todas");

  // ─── Fetch ────────────────────────────────────────────────────────────────
  useVisibleTask$(async () => {
    try {
      const token = localStorage.getItem("accessToken") ?? sessionStorage.getItem("accessToken");
      const res = await fetch(`${API_URL}/business`, {
        headers: {
          "Content-Type": "application/json",
          ...(token ? { Authorization: `Bearer ${token}` } : {}),
        },
      });
      if (!res.ok) throw new Error(`Erro ${res.status}`);
      businesses.value = await res.json();
    } catch (e: any) {
      errorMsg.value = "Erro ao carregar empresas: " + e.message;
    } finally {
      isLoading.value = false;
    }
  });

  // ─── Derived ──────────────────────────────────────────────────────────────
  const filtered = useComputed$(() => {
    const q = search.value.toLowerCase();
    return businesses.value.filter((b) => {
      const matchSearch =
        q === "" ||
        b.name?.toLowerCase().includes(q) ||
        b.cnpj?.includes(q);

      const matchFilter =
        activeFilter.value === "todas" || b.situation === activeFilter.value;

      return matchSearch && matchFilter;
    });
  });

  // ─── Delete handler ───────────────────────────────────────────────────────
  const handleDelete = $(async () => {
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
      isConfirmOpen.value  = false;
    };
  });


  return (
    <div class={[styles.layoutWrapper, isNavbarCollapsed.value ? styles.collapsedLayout : ""]}>
      <Navbar
        isCollapsed={isNavbarCollapsed.value}
        onToggle$={() => (isNavbarCollapsed.value = !isNavbarCollapsed.value)}
      />

      <div class={styles.empresasContainer}>
        {/* ── Header ────────────────────────────────────────────────────── */}
        <header class={styles.header}>
          <div
            class={styles.menuIcon}
            onClick$={() => (isNavbarCollapsed.value = !isNavbarCollapsed.value)}
          >
            <svg width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
              <line x1="3" y1="12" x2="21" y2="12" />
              <line x1="3" y1="6"  x2="21" y2="6"  />
              <line x1="3" y1="18" x2="21" y2="18" />
            </svg>
          </div>
          <h1 class={styles.headerTitle}>Empresas</h1>
        </header>

        <main class={styles.content}>
          {/* ── KPI Cards (gerados via config) ────────────────────────── */}
          <div class={styles.kpiCards}>
            {EMPRESA_KPI_CONFIG.map((kpi) => (
              <div key={kpi.label} class={`${styles.kpiCard} ${styles[kpi.colorClass]}`}>
                <div class={styles.kpiTitle}>{kpi.label}</div>
                <div class={styles.kpiValueRow}>
                  <div class={styles.kpiIconWrapper}>
                    <EmpresaKpiIcon icon={kpi.icon} />
                  </div>
                  <p class={styles.kpiValue}>
                    {isLoading.value ? "..." : kpi.count(businesses.value)}
                  </p>
                </div>
              </div>
            ))}
          </div>

          {/* ── Toolbar ───────────────────────────────────────────────── */}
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
                  <line x1="12" y1="5" x2="12" y2="19" />
                  <line x1="5" y1="12" x2="19" y2="12" />
                </svg>
                Novo
              </button>
            </div>

            <div class={styles.toolbarRight}>
              {FILTER_OPTIONS.map((f) => {
                const color = getStatusColor(f);
                const isActive = activeFilter.value === f;
                return (
                  <button
                    key={f}
                    class={`${styles.filterPill} ${isActive ? styles.filterActive : ""}`}
                    style={{
                      borderColor:     isActive ? color : "transparent",
                      color:           isActive ? color : "#718096",
                      backgroundColor: isActive ? `${color}1A` : "transparent",
                    }}
                    onClick$={() => (activeFilter.value = f)}
                  >
                    {capitalize(f)}
                  </button>
                );
              })}
            </div>
          </div>

          {errorMsg.value && (
            <p style={{ color: "red", padding: "1rem" }}>{errorMsg.value}</p>
          )}

          {/* ── Tabela ────────────────────────────────────────────────── */}
          <div class={styles.tableContainer}>
            <table class={styles.companiesTable}>
              <thead>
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
                    <td colSpan={6} style={{ textAlign: "center", padding: "2rem" }}>Carregando...</td>
                  </tr>
                ) : filtered.value.length === 0 ? (
                  <tr>
                    <td colSpan={6} style={{ textAlign: "center", padding: "2rem" }}>Nenhuma empresa encontrada.</td>
                  </tr>
                ) : (
                  filtered.value.map((business) => (
                    <tr key={business.id}>
                      <td>
                        <div class={styles.companyCell}>
                          <div class={styles.companyLogo}>
                            <svg width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="#5edb32" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                              <rect x="4" y="2" width="16" height="20" rx="2" />
                              <path d="M9 22v-4h6v4" />
                            </svg>
                          </div>
                          {business.name}
                        </div>
                      </td>
                      <td>{formatCNPJ(business.cnpj)}</td>
                      <td>
                        {formatPhone(business.phone ?? "")}
                        <br />
                        {business.email ?? "Sem email"}
                      </td>
                      <td>{business.address ?? "—"}</td>
                      <td>
                        <span class={`${styles.badge} ${styles[`badge_${business.situation}`]}`}>
                          {business.situation}
                        </span>
                      </td>
                      <td>
                        <div class={styles.actionCell}>
                          {/* Editar */}
                          <button
                            class={styles.actionBtn}
                            onClick$={() => {
                              editingBusiness.value = business;
                              isModalOpen.value = true;
                            }}
                          >
                            <svg class={`${styles.actionIcon} ${styles.edit}`} width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                              <path d="M11 4H4a2 2 0 0 0-2 2v14a2 2 0 0 0 2 2h14a2 2 0 0 0 2-2v-7" />
                              <path d="M18.5 2.5a2.121 2.121 0 0 1 3 3L12 15l-4 1 1-4 9.5-9.5z" />
                            </svg>
                          </button>
                          {/* Deletar */}
                          <button
                            class={styles.actionBtn}
                            onClick$={() => {
                              deletingBusiness.value = business;
                              isConfirmOpen.value = true;
                            }}
                          >
                            <svg class={`${styles.actionIcon} ${styles.delete}`} width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                              <polyline points="3 6 5 6 21 6" />
                              <path d="M19 6v14a2 2 0 0 1-2 2H7a2 2 0 0 1-2-2V6m3 0V4a2 2 0 0 1 2-2h4a2 2 0 0 1 2 2v2" />
                              <line x1="10" y1="11" x2="10" y2="17" />
                              <line x1="14" y1="11" x2="14" y2="17" />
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
        </main>
      </div>

      {/* ── Modais ────────────────────────────────────────────────────────── */}
      <AddCompanyModal
        isOpen={isModalOpen.value}
        editingBusiness={editingBusiness.value}
        onClose$={() => {
          isModalOpen.value    = false;
          editingBusiness.value = null;
        }}
      />
      <ConfirmModal
        isOpen={isConfirmOpen.value}
        title="Confirmar Exclusão"
        message={`Deseja excluir a empresa "${deletingBusiness.value?.name}"? Esta ação não pode ser desfeita.`}
        onCancel$={() => {
          isConfirmOpen.value    = false;
          deletingBusiness.value = null;
        }}
        onConfirm$={handleDelete}
      />
    </div>
  );
});

export const head: DocumentHead = {
  title: "NatyTraining - Empresas",
};