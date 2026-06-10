import { component$, useSignal, useVisibleTask$, useComputed$, $, useContext } from "@builder.io/qwik";
import type { DocumentHead } from "@builder.io/qwik-city";
// import { Navbar } from "../../../components/navbar/navbar";
import styles from "./dashboard.module.css";
import CompanyFilterModal, { type Company } from "../../../components/company-filter-modal/company-filter-modal";
import DateFilterModal from "../../../components/date-filter-modal/date-filter-modal";
import { KpiIcon } from "../../../components/Icons/KpiIcon";
import { getStatusColor, getStatusBgColor, getStatusHoverBgColor } from "../../../utils/status";
import { KPI_CONFIG, TABLE_TABS, TAB_STATUS_MAP } from "../../../utils/kpiConfig";

import { NavbarContext } from "../../../context/navbar-context";

const API_URL = "http://localhost:8080";
const PAGE_SIZE = 15;

export interface DashboardTask {
  id: string;
  name: string;
  company: string;
  user: string;
  department: string;
  status: string;
  statusColor: string;
  lastUpdate: string;
  dateLong: string;
  day: string;
  time: string;
  description: string;
}

/** Mapeia o payload da API para DashboardTask */
const mapTask = (t: any): DashboardTask => {
  const rawDate = t.createdAt || new Date().toISOString();
  const dateObj = new Date(rawDate);
  const valid = !isNaN(dateObj.getTime());

  return {
    id:          t.id ?? Math.random().toString(),
    name:        t.name || "Task sem nome",
    company:     t.business || "Empresa não informada",
    user:        t.responsible || "Não atribuído",
    department:  t.department || "Sem departamento",
    status:      t.status || "Pendente",
    statusColor: getStatusColor(t.status),
    lastUpdate:  valid ? dateObj.toLocaleDateString("pt-BR") : rawDate,
    dateLong:    valid ? dateObj.toLocaleDateString("pt-BR", { day: "2-digit", month: "long", year: "numeric" }) : rawDate,
    day:         valid ? String(dateObj.getDate()).padStart(2, "0") : "00",
    time:        valid ? dateObj.toLocaleTimeString("pt-BR", { hour: "2-digit", minute: "2-digit" }) : "",
    description: t.step || "",
  };
};

/** Um evento da linha do tempo (trilha de auditoria) vindo de GET /history. */
export interface AuditEvent {
  id: string;
  taskName: string;
  business: string;
  actor: string;
  action: string;
  description: string;
  status: string;
  statusColor: string;
  day: string;
  time: string;
  dateLong: string;
}

/** Mapeia o payload de AuditEventResponse para AuditEvent. */
const mapEvent = (e: any): AuditEvent => {
  const dateObj = new Date(e.at);
  const valid = !isNaN(dateObj.getTime());

  return {
    id:          String(e.rev ?? Math.random()),
    taskName:    e.taskName || "Tarefa",
    business:    e.business || "Empresa não informada",
    actor:       e.actor || "system",
    action:      e.action || "UPDATED",
    description: e.description || "",
    status:      e.status || "pendente",
    statusColor: getStatusColor(e.status),
    day:         valid ? String(dateObj.getDate()).padStart(2, "0") : "00",
    time:        valid ? dateObj.toLocaleTimeString("pt-BR", { hour: "2-digit", minute: "2-digit" }) : "",
    dateLong:    valid ? dateObj.toLocaleDateString("pt-BR", { day: "2-digit", month: "long", year: "numeric" }) : "",
  };
};

export default component$(() => {
  const isNavbarCollapsed = useContext(NavbarContext);
  const activeTab          = useSignal<string>("Todas");
  const isCompanyModalOpen = useSignal(false);
  const isDateModalOpen    = useSignal(false);
  const tasksData          = useSignal<DashboardTask[]>([]);
  const isLoading          = useSignal(true);
  const errorMsg           = useSignal("");

  // Linha do tempo / trilha de auditoria (GET /history)
  const historyData        = useSignal<AuditEvent[]>([]);
  const isHistoryLoading   = useSignal(true);
  const historyError       = useSignal("");
  
  // Signals para os filtros
  const dateFilter          = useSignal<{ start: string; end: string } | null>(null);
  const activeCompanyFilter = useSignal<Company | null>(null); // Guardará a empresa selecionada
  const currentPage         = useSignal(1);

  // ─── Fetch Lógica Centralizada ────────────────────────────────────────────
  const fetchTasksData = $(async (company: Company | null) => {
    isLoading.value = true;
    errorMsg.value = "";
    try {
      const token = localStorage.getItem("accessToken") ?? sessionStorage.getItem("accessToken");
      const headers: HeadersInit = {
        "Content-Type": "application/json",
        ...(token ? { Authorization: `Bearer ${token}` } : {}),
      };

      // endpoint baseado na existência do filtro
      const endpoint = company 
        ? `${API_URL}/task/filter/${company.id}` 
        : `${API_URL}/task`;

      const res = await fetch(endpoint, { headers });
      if (!res.ok) throw new Error(`HTTP ${res.status}`);

      tasksData.value = (await res.json()).map(mapTask);
    } catch (e: any) {
      errorMsg.value = "Erro ao carregar dados: " + e.message;
    } finally {
      isLoading.value = false;
    }
  });

  // ─── Fetch da linha do tempo (auditoria) ──────────────────────────────────
  const fetchHistory = $(async (company: Company | null, dates: { start: string; end: string } | null) => {
    isHistoryLoading.value = true;
    historyError.value = "";
    try {
      const token = localStorage.getItem("accessToken") ?? sessionStorage.getItem("accessToken");
      const headers: HeadersInit = {
        "Content-Type": "application/json",
        ...(token ? { Authorization: `Bearer ${token}` } : {}),
      };

      const params = new URLSearchParams();
      if (company) params.set("businessId", company.id);
      if (dates?.start) params.set("from", dates.start);
      if (dates?.end) params.set("to", dates.end);
      params.set("size", "100");

      const res = await fetch(`${API_URL}/history?${params.toString()}`, { headers });
      if (!res.ok) throw new Error(`HTTP ${res.status}`);

      historyData.value = (await res.json()).map(mapEvent);
    } catch (e: any) {
      historyError.value = "Erro ao carregar histórico: " + e.message;
    } finally {
      isHistoryLoading.value = false;
    }
  });

  // Carregamento inicial da página
  useVisibleTask$(async () => {
    await Promise.all([
      fetchTasksData(activeCompanyFilter.value),
      fetchHistory(activeCompanyFilter.value, dateFilter.value),
    ]);
  });

  // ─── Derived data ─────────────────────────────────────────────────────────
  const filteredData = useComputed$(() => {
    let data = tasksData.value;

    // Filtro por aba
    const targets = TAB_STATUS_MAP[activeTab.value];
    if (targets) {
      data = data.filter((row) => targets.includes(row.status?.toLowerCase()));
    }

    // Filtro por data
    if (dateFilter.value?.start || dateFilter.value?.end) {
      const start = dateFilter.value?.start ? new Date(dateFilter.value.start) : null;
      const end   = dateFilter.value?.end   ? new Date(dateFilter.value.end)   : null;

      data = data.filter((row) => {
        const rowDate = new Date(row.lastUpdate.split("/").reverse().join("-"));
        if (isNaN(rowDate.getTime())) return true;
        if (start && rowDate < start) return false;
        if (end   && rowDate > end)   return false;
        return true;
      });
    }

    return data;
  });

  const totalPages = useComputed$(() => Math.max(1, Math.ceil(filteredData.value.length / PAGE_SIZE)));

  const pagedData = useComputed$(() => {
    const page = currentPage.value;
    return filteredData.value.slice((page - 1) * PAGE_SIZE, page * PAGE_SIZE);
  });

  const countByStatuses = (statuses: string[]) =>
    tasksData.value.filter((d) => statuses.includes(d.status?.toLowerCase())).length;

  return (
    <div class={[styles.layoutWrapper, isNavbarCollapsed.value ? styles.collapsedLayout : ""]}>

      <div class={styles.mainContainer}>
        {/* ── Header ────────────────────────────────────────────────────── */}
        <header class={styles.header}>
          <div class={styles.headerLeft}>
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
            <h1 class={styles.headerTitle}>Dashboard</h1>
          </div>
        </header>

        {/* ── Filters ───────────────────────────────────────────────────── */}
        <div class={styles.topFilters}>
          <button
            class={[styles.filterButton, dateFilter.value ? styles.filterButtonActive : ""].join(" ")}
            onClick$={() => (isDateModalOpen.value = true)}
          >
            <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
              <polygon points="22 3 2 3 10 12.46 10 19 14 21 14 12.46 22 3" />
            </svg>
            {dateFilter.value ? (<> Filtrar Datas:{" "} <strong>{dateFilter.value.start}</strong> ➝ <strong>{dateFilter.value.end}</strong> </>) : "Filtrar Datas"}
          </button>

          <button 
            class={[styles.filterButton, activeCompanyFilter.value ? styles.filterButtonActive : ""].join(" ")} 
            onClick$={() => (isCompanyModalOpen.value = true)}
          >
            <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
              <rect x="3"  y="3"  width="7" height="7" />
              <rect x="14" y="3"  width="7" height="7" />
              <rect x="14" y="14" width="7" height="7" />
              <rect x="3"  y="14" width="7" height="7" />
            </svg>
            {activeCompanyFilter.value ? (<>Empresa:{" "} <strong>{activeCompanyFilter.value.name}</strong></>) : "Filtrar Empresa"}
          </button>
        </div>

        {/* ── Content ───────────────────────────────────────────────────── */}
        <div class={styles.contentGrid}>

          {/* Timeline — trilha de auditoria (linha do tempo de implantação) */}
          <div class={styles.timelineContainer}>
            <div class={styles.timelineScroll}>
              {isHistoryLoading.value ? (
                <div style={{ padding: "1rem", color: "#666" }}>Carregando histórico...</div>
              ) : historyError.value ? (
                <div style={{ padding: "1rem", color: "red" }}>{historyError.value}</div>
              ) : historyData.value.length === 0 ? (
                <div style={{ padding: "1rem", color: "#666" }}>Nenhum evento encontrado para este filtro.</div>
              ) : (
                historyData.value.map((item) => (
                  <div class={styles.timelineItem} key={item.id}>
                    <div class={styles.timelineLine} />
                    <div class={styles.timelineMarker}>
                      <span class={styles.markerDay}>{item.day}</span>
                    </div>
                    <div class={styles.timelineCard}>
                      <div class={styles.cardHeader} style={{ background: item.statusColor }}>
                        <div class={styles.cardTitleArea}>
                          <span class={styles.cardTitle}>{item.taskName}</span>
                          <span class={styles.cardSubtitle}>
                            <svg width="12" height="12" viewBox="0 0 24 24" fill="currentColor" stroke="none" style={{ marginRight: "4px" }}>
                              <path d="M12 2C6.48 2 2 6.48 2 12s4.48 10 10 10 10-4.48 10-10S17.52 2 12 2zm0 18c-4.41 0-8-3.59-8-8s3.59-8 8-8 8 3.59 8 8-3.59 8-8 8zm-1-13h2v6h-2zm0 8h2v2h-2z" />
                            </svg>
                            {item.business}
                          </span>
                        </div>
                        <span class={styles.statusBadge} style={{ color: item.statusColor }}>
                          {item.status}
                        </span>
                      </div>

                      <div class={styles.cardBody}>
                        <p class={styles.cardText} style={{ color: "#475569" }}>
                          <strong>{item.actor}</strong> {item.description}
                        </p>
                      </div>

                      <div class={styles.cardFooter}>
                        <div class={styles.footerLeft}>
                          <svg width="12" height="12" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                            <rect x="3" y="4" width="18" height="18" rx="2" ry="2" />
                            <line x1="16" y1="2" x2="16" y2="6" />
                            <line x1="8"  y1="2" x2="8"  y2="6" />
                            <line x1="3"  y1="10" x2="21" y2="10" />
                          </svg>
                          <span>{item.dateLong}</span>
                          <svg width="12" height="12" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                            <path d="M20 21v-2a4 4 0 0 0-4-4H8a4 4 0 0 0-4 4v2" />
                            <circle cx="12" cy="7" r="4" />
                          </svg>
                          <span>{item.actor}</span>
                        </div>
                        <div class={styles.footerRight}>{item.time}</div>
                      </div>
                    </div>
                  </div>
                ))
              )}
            </div>
          </div>

          {/* Right Column */}
          <div class={styles.rightColumn}>

            {/* ── KPIs ─────────────────── */}
            <div class={styles.kpiGrid}>
              {KPI_CONFIG.map((kpi) => (
                <div class={styles.kpiCard} key={kpi.label}>
                  <div class={styles.kpiCardHeader}>{kpi.label}</div>
                  <div class={styles.kpiCardBody}>
                    <div class={styles.kpiIconWrapper} style={{ background: kpi.color }}>
                      <KpiIcon icon={kpi.icon} />
                    </div>
                    <span class={styles.kpiValue}>
                      {isLoading.value ? "..." : countByStatuses(kpi.statuses)}
                    </span>
                  </div>
                </div>
              ))}
            </div>

            {/* ── Table ─────────────────────────────────────────────────── */}
            <div class={styles.tableSection}>
              <div class={styles.tabs}>
                {TABLE_TABS.map((tab) => (
                  <button
                    key={tab}
                    class={[styles.tabButton, activeTab.value === tab ? styles.activeTab : ""].join(" ")}
                    style={{
                      "--tab-color":          getStatusColor(tab),
                      "--tab-border-color":   getStatusColor(tab),
                      "--tab-bg-color":       getStatusBgColor(tab),
                      "--tab-hover-bg-color": getStatusHoverBgColor(tab),
                    }}
                    onClick$={() => {
                      activeTab.value  = tab;
                      currentPage.value = 1;
                    }}
                  >
                    {tab}
                  </button>
                ))}
              </div>

              {errorMsg.value && (
                <p style={{ color: "red", padding: "1rem" }}>{errorMsg.value}</p>
              )}

              <div class={styles.tableWrapper}>
                <table class={styles.dataTable}>
                  <thead>
                    <tr>
                      <th>TASK</th>
                      <th>EMPRESA</th>
                      <th>USUÁRIO</th>
                      <th>DEPARTAMENTO</th>
                      <th>SITUAÇÃO</th>
                      <th>ÚLTIMA ATUALIZAÇÃO</th>
                    </tr>
                  </thead>
                  <tbody>
                    {isLoading.value ? (
                      <tr>
                        <td colSpan={6} style={{ textAlign: "center", padding: "2rem" }}>Carregando...</td>
                      </tr>
                    ) : pagedData.value.length === 0 ? (
                      <tr>
                        <td colSpan={6} style={{ textAlign: "center", padding: "2rem" }}>Nenhum dado encontrado para esta situação.</td>
                      </tr>
                    ) : (
                      pagedData.value.map((row, idx) => (
                        <tr key={row.id || idx}>
                          <td><strong>{row.name}</strong></td>
                          <td>{row.company}</td>
                          <td>{row.user}</td>
                          <td>{row.department}</td>
                          <td>
                            <span
                              class={styles.statusPill}
                              style={{ color: getStatusColor(row.status), borderColor: getStatusColor(row.status) }}
                            >
                              {row.status}
                            </span>
                          </td>
                          <td>{row.lastUpdate}</td>
                        </tr>
                      ))
                    )}
                  </tbody>
                </table>
              </div>

              {/* ── Paginação dinâmica ──────────────────────────────────── */}
              <div class={styles.pagination}>
                {Array.from({ length: totalPages.value }, (_, i) => i + 1).map((page) => (
                  <button
                    key={page}
                    class={currentPage.value === page ? styles.pageBtnActive : styles.pageBtn}
                    onClick$={() => (currentPage.value = page)}
                  >
                    {page}
                  </button>
                ))}
              </div>
            </div>
          </div>
        </div>
      </div>

      {/* ── Modais ──────────────────────────────────────────────────────────── */}
      <CompanyFilterModal
        isOpen={isCompanyModalOpen.value}
        activeFilter={activeCompanyFilter.value}
        onClose$={() => (isCompanyModalOpen.value = false)}
        onApply$={async (selectedCompany) => {
          isCompanyModalOpen.value = false;
          activeCompanyFilter.value = selectedCompany;
          currentPage.value = 1; // Volta para a primeira página ao aplicar o filtro
          await Promise.all([
            fetchTasksData(selectedCompany),        // KPIs + tabela
            fetchHistory(selectedCompany, dateFilter.value), // linha do tempo
          ]);
        }}
      />
      <DateFilterModal
        isOpen={isDateModalOpen.value}
        activeFilter={dateFilter.value}
        onClose$={() => (isDateModalOpen.value = false)}
        onApply$={async (start, end) => {
          dateFilter.value  = start || end ? { start, end } : null;
          currentPage.value = 1;
          isDateModalOpen.value = false;
          await fetchHistory(activeCompanyFilter.value, dateFilter.value); // recarrega a linha do tempo (filtro server-side)
        }}
      />
    </div>
  );
});

export const head: DocumentHead = {
  title: "NatyTraining - Dashboard",
};