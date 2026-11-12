import { component$, useSignal, useVisibleTask$, useComputed$, $, useContext, type PropFunction } from "@builder.io/qwik";
import type { DocumentHead } from "@builder.io/qwik-city";
import styles from "./dashboard.module.css";
import CompanyFilterModal, { type Company } from "../../../components/company-filter-modal/company-filter-modal";
import DateFilterModal from "../../../components/date-filter-modal/date-filter-modal";
import { KpiIcon } from "../../../components/Icons/KpiIcon";
import { getStatusColor, getStatusBgColor, getStatusHoverBgColor } from "../../../utils/status";
import { KPI_CONFIG, TABLE_TABS, TAB_STATUS_MAP } from "../../../utils/kpiConfig";
import { NavbarContext } from "../../../context/navbar-context";
import { apiFetch, API_URL } from "../../../utils/api";
import { PageLoading } from "../../../components/page-loading/page-loading";

const PAGE_SIZE = 15;

// ─── TIPOS ───────────────────────────────────────────────────────────────────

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

export interface AuditEvent {
  id: string;
  taskName: string;
  business: string;
  actor: string;
  action: string;
  description: string;
  status: string;
  statusColor: string;
  /** The attempt's percentage, for QUIZ_PASSED / QUIZ_FAILED events. */
  score: number | null;
  day: string;
  time: string;
  dateLong: string;
}

const QUIZ_ACTIONS = ["QUIZ_PASSED", "QUIZ_FAILED"];

// ─── UTILITÁRIOS ─────────────────────────────────────────────────────────────

/** Gera um ID de fallback único e estável (sem Math.random) */
let _fallbackIdCounter = 0;
const fallbackId = () => `__fallback_${++_fallbackIdCounter}`;

/** Extrai campos de data formatados a partir de uma string ISO */
const parseDateFields = (rawDate: string) => {
  const dateObj = new Date(rawDate);
  const valid = !isNaN(dateObj.getTime());

  return {
    lastUpdate: valid ? dateObj.toLocaleDateString("pt-BR") : rawDate,
    dateLong: valid
      ? dateObj.toLocaleDateString("pt-BR", { day: "2-digit", month: "long", year: "numeric" })
      : rawDate,
    day: valid ? String(dateObj.getDate()).padStart(2, "0") : "00",
    time: valid
      ? dateObj.toLocaleTimeString("pt-BR", { hour: "2-digit", minute: "2-digit" })
      : "",
  };
};

const mapTask = (t: any): DashboardTask => {
  const rawDate = t.createdAt || new Date().toISOString();
  return {
    id: t.id ?? fallbackId(),
    name: t.name || "Task sem nome",
    company: t.business || "Empresa não informada",
    user: t.responsible || "Não atribuído",
    department: t.department || "Sem departamento",
    status: t.status || "Pendente",
    statusColor: getStatusColor(t.status),
    description: t.step || "",
    ...parseDateFields(rawDate),
  };
};

const mapEvent = (e: any): AuditEvent => {
  return {
    // `id` is unique per event; a quiz attempt and the move it causes share one `rev`
    id: String(e.id ?? e.rev ?? fallbackId()),
    taskName: e.taskName || "Tarefa",
    business: e.business || "Empresa não informada",
    actor: e.actor || "system",
    action: e.action || "UPDATED",
    description: e.description || "",
    status: e.status || "pendente",
    statusColor: getStatusColor(e.status),
    score: typeof e.score === "number" ? e.score : null,
    ...parseDateFields(e.at),
  };
};

// ─── COMPONENTE: Calendário Customizado (Logs) ────────────────────────────────

interface LogCalendarProps {
  isOpen: boolean;
  onApply$: PropFunction<(start: string, end: string) => void | Promise<void>>;
  onClear$: PropFunction<() => void | Promise<void>>;
  onClose$: PropFunction<() => void>;
}

export const CustomLogCalendar = component$<LogCalendarProps>(({ isOpen, onApply$, onClear$, onClose$ }) => {
  const currentMonth = useSignal(new Date());
  const startDate = useSignal<Date | null>(null);
  const endDate = useSignal<Date | null>(null);

  const daysInMonth = useComputed$(() => {
    const { value: d } = currentMonth;
    return new Date(d.getFullYear(), d.getMonth() + 1, 0).getDate();
  });

  const firstDayOfMonth = useComputed$(() => {
    const { value: d } = currentMonth;
    return new Date(d.getFullYear(), d.getMonth(), 1).getDay();
  });

  const monthName = useComputed$(() =>
    currentMonth.value.toLocaleDateString("pt-BR", { month: "long", year: "numeric" })
  );

  const prevMonth = $(() => {
    const d = currentMonth.value;
    currentMonth.value = new Date(d.getFullYear(), d.getMonth() - 1, 1);
  });

  const nextMonth = $(() => {
    const d = currentMonth.value;
    currentMonth.value = new Date(d.getFullYear(), d.getMonth() + 1, 1);
  });

  const selectDate = $((day: number) => {
    const selected = new Date(currentMonth.value.getFullYear(), currentMonth.value.getMonth(), day);
    if (!startDate.value || (startDate.value && endDate.value)) {
      startDate.value = selected;
      endDate.value = null;
    } else if (selected < startDate.value) {
      startDate.value = selected;
    } else {
      endDate.value = selected;
    }
  });

  const handleApply = $(() => {
    if (!startDate.value) return;
    const startStr = startDate.value.toISOString().split("T")[0];
    const endStr = endDate.value ? endDate.value.toISOString().split("T")[0] : startStr;
    onApply$(startStr, endStr);
  });

  const handleClear = $(() => {
    startDate.value = null;
    endDate.value = null;
    onClear$();
  });

  if (!isOpen) return null;

  return (
    <div class={styles.logCalendarPopover}>
      <div class={styles.calendarHeader}>
        <button onClick$={prevMonth} class={styles.arrowBtn}>{"<"}</button>
        <span class={styles.monthTitle}>{monthName.value}</span>
        <button onClick$={nextMonth} class={styles.arrowBtn}>{">"}</button>
      </div>

      <div class={styles.weekDays}>
        {["Dom", "Seg", "Ter", "Qua", "Qui", "Sex", "Sáb"].map((d) => (
          <span key={d}>{d}</span>
        ))}
      </div>

      <div class={styles.daysGrid}>
        {Array.from({ length: firstDayOfMonth.value }).map((_, i) => (
          <div key={`empty-${i}`} />
        ))}
        {Array.from({ length: daysInMonth.value }).map((_, i) => {
          const day = i + 1;
          const curr = new Date(currentMonth.value.getFullYear(), currentMonth.value.getMonth(), day);
          const isSelected =
            (startDate.value && curr.getTime() === startDate.value.getTime()) ||
            (endDate.value && curr.getTime() === endDate.value.getTime());
          const isInRange =
            startDate.value &&
            endDate.value &&
            curr > startDate.value &&
            curr < endDate.value;

          return (
            <button
              key={day}
              onClick$={() => selectDate(day)}
              class={[
                styles.dayBtn,
                isSelected ? styles.selectedDay : "",
                isInRange ? styles.inRangeDay : "",
              ].join(" ")}
            >
              {day}
            </button>
          );
        })}
      </div>

      <div class={styles.calendarFooter}>
        <button class={styles.clearBtn} onClick$={handleClear}>Limpar</button>
        <div style={{ display: "flex", gap: "8px" }}>
          <button class={styles.cancelBtn} onClick$={onClose$}>Cancelar</button>
          <button class={styles.applyBtn} onClick$={handleApply}>Aplicar</button>
        </div>
      </div>
    </div>
  );
});

// ─── COMPONENTE PRINCIPAL ─────────────────────────────────────────────────────

export default component$(() => {
  const isNavbarCollapsed = useContext(NavbarContext);

  // Estado de carregamento
  const isPageLoading = useSignal(true);
  const isLoading = useSignal(true);
  const isHistoryLoading = useSignal(true);
  const errorMsg = useSignal("");
  const historyError = useSignal("");

  // Dados
  const tasksData = useSignal<DashboardTask[]>([]);
  const historyData = useSignal<AuditEvent[]>([]);

  // Filtros globais (tabela + histórico)
  const activeTab = useSignal<string>("Todas");
  const dateFilter = useSignal<{ start: string; end: string } | null>(null);
  const activeCompanyFilter = useSignal<Company | null>(null);
  const currentPage = useSignal(1);

  // Filtro exclusivo dos logs
  const logDateFilter = useSignal<{ start: string; end: string } | null>(null);

  // Controle de modais
  const isCompanyModalOpen = useSignal(false);
  const isDateModalOpen = useSignal(false);
  const isLogCalendarOpen = useSignal(false);

  // ─── Fetches ───────────────────────────────────────────────────────────────

  const fetchTasksData = $(async (company: Company | null) => {
    isLoading.value = true;
    errorMsg.value = "";
    try {
      const endpoint = company
        ? `${API_URL}/task/filter/${company.id}`
        : `${API_URL}/task`;

      const res = await apiFetch(endpoint, { headers: { "Content-Type": "application/json" } });
      if (!res.ok) throw new Error(`HTTP ${res.status}`);
      tasksData.value = (await res.json()).map(mapTask);
    } catch (e: any) {
      errorMsg.value = "Erro ao carregar dados: " + e.message;
    } finally {
      isLoading.value = false;
    }
  });

  const fetchHistory = $(async (
    company: Company | null,
    dates: { start: string; end: string } | null
  ) => {
    isHistoryLoading.value = true;
    historyError.value = "";
    try {
      const params = new URLSearchParams();
      if (company) params.set("businessId", company.id);
      if (dates?.start) params.set("from", dates.start);
      if (dates?.end) params.set("to", dates.end);
      params.set("size", "100");

      const res = await apiFetch(`${API_URL}/history?${params.toString()}`, {
        headers: { "Content-Type": "application/json" },
      });
      if (!res.ok) throw new Error(`HTTP ${res.status}`);
      historyData.value = (await res.json()).map(mapEvent);
    } catch (e: any) {
      historyError.value = "Erro ao carregar histórico: " + e.message;
    } finally {
      isHistoryLoading.value = false;
    }
  });

  useVisibleTask$(async () => {
    await Promise.all([
      fetchTasksData(activeCompanyFilter.value),
      fetchHistory(activeCompanyFilter.value, logDateFilter.value || dateFilter.value),
    ]);
    isPageLoading.value = false;
  });

  // ─── Dados computados ──────────────────────────────────────────────────────

  const filteredData = useComputed$(() => {
    let data = tasksData.value;
    const targets = TAB_STATUS_MAP[activeTab.value];

    if (targets) {
      data = data.filter((row) => targets.includes(row.status?.toLowerCase()));
    }

    if (dateFilter.value?.start || dateFilter.value?.end) {
      const start = dateFilter.value?.start ? new Date(dateFilter.value.start) : null;
      const end = dateFilter.value?.end ? new Date(dateFilter.value.end) : null;

      data = data.filter((row) => {
        const rowDate = new Date(row.lastUpdate.split("/").reverse().join("-"));
        if (isNaN(rowDate.getTime())) return true;
        if (start && rowDate < start) return false;
        if (end && rowDate > end) return false;
        return true;
      });
    }

    return data;
  });

  const totalPages = useComputed$(() =>
    Math.max(1, Math.ceil(filteredData.value.length / PAGE_SIZE))
  );

  const pagedData = useComputed$(() => {
    const page = currentPage.value;
    return filteredData.value.slice((page - 1) * PAGE_SIZE, page * PAGE_SIZE);
  });

  // Contagem de tasks por status para os KPIs
  const countByStatuses = (statuses: string[]) =>
    tasksData.value.filter((d) => statuses.includes(d.status?.toLowerCase())).length;

  // ─── Render ────────────────────────────────────────────────────────────────

  return (
    <div class={[styles.layoutWrapper, isNavbarCollapsed.value ? styles.collapsedLayout : ""]}>
      <div class={styles.mainContainer}>

        {isPageLoading.value && <PageLoading />}

        {/* Header */}
        <header class={styles.header}>
          <div class={styles.headerLeft}>
            <div
              class={styles.menuIcon}
              onClick$={() => (isNavbarCollapsed.value = !isNavbarCollapsed.value)}
            >
              <svg width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                <line x1="3" y1="12" x2="21" y2="12" />
                <line x1="3" y1="6" x2="21" y2="6" />
                <line x1="3" y1="18" x2="21" y2="18" />
              </svg>
            </div>
            <h1 class={styles.headerTitle}>Dashboard</h1>
          </div>
        </header>

        {/* Filtros Globais */}
        <div class={styles.topFilters}>
          {/* Filtro: Data */}
          <div
            class={[styles.filterButton, dateFilter.value ? styles.filterButtonActive : ""].join(" ")}
            onClick$={() => (isDateModalOpen.value = true)}
            role="button"
            tabIndex={0}
          >
            <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
              <polygon points="22 3 2 3 10 12.46 10 19 14 21 14 12.46 22 3" />
            </svg>
            {dateFilter.value ? (
              <>
                <span class={styles.filterText}>
                  Datas: <strong>{dateFilter.value.start}</strong> ➝ <strong>{dateFilter.value.end}</strong>
                </span>
                <button
                  class={styles.clearFilterBtn}
                  title="Limpar Data"
                  onClick$={async (e) => {
                    e.stopPropagation();
                    dateFilter.value = null;
                    currentPage.value = 1;
                    await fetchHistory(activeCompanyFilter.value, logDateFilter.value || null);
                  }}
                >
                  <svg width="12" height="12" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                    <line x1="18" y1="6" x2="6" y2="18" />
                    <line x1="6" y1="6" x2="18" y2="18" />
                  </svg>
                </button>
              </>
            ) : (
              "Filtrar Datas"
            )}
          </div>

          {/* Filtro: Empresa */}
          <div
            class={[styles.filterButton, activeCompanyFilter.value ? styles.filterButtonActive : ""].join(" ")}
            onClick$={() => (isCompanyModalOpen.value = true)}
            role="button"
            tabIndex={0}
          >
            <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
              <rect x="3" y="3" width="7" height="7" />
              <rect x="14" y="3" width="7" height="7" />
              <rect x="14" y="14" width="7" height="7" />
              <rect x="3" y="14" width="7" height="7" />
            </svg>
            {activeCompanyFilter.value ? (
              <>
                <span class={styles.filterText}>
                  Empresa: <strong>{activeCompanyFilter.value.name}</strong>
                </span>
                <button
                  class={styles.clearFilterBtn}
                  title="Limpar Empresa"
                  onClick$={async (e) => {
                    e.stopPropagation();
                    activeCompanyFilter.value = null;
                    currentPage.value = 1;
                    await Promise.all([
                      fetchTasksData(null),
                      fetchHistory(null, logDateFilter.value || dateFilter.value),
                    ]);
                  }}
                >
                  <svg width="12" height="12" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                    <line x1="18" y1="6" x2="6" y2="18" />
                    <line x1="6" y1="6" x2="18" y2="18" />
                  </svg>
                </button>
              </>
            ) : (
              "Filtrar Empresa"
            )}
          </div>
        </div>

        {/* Grid Principal */}
        <div class={styles.contentGrid}>

          {/* Timeline / Histórico */}
          <div class={styles.timelineContainer}>
            <div class={styles.timelineScroll}>
              {historyError.value ? (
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
                        {QUIZ_ACTIONS.includes(item.action) && (
                          <span
                            class={[
                              styles.quizBadge,
                              item.action === "QUIZ_PASSED" ? styles.quizPassed : styles.quizFailed,
                            ]}
                          >
                            Questionário
                            {item.score !== null && ` ${item.score}%`}
                            {" · "}
                            {item.action === "QUIZ_PASSED" ? "Aprovado" : "Reprovado"}
                          </span>
                        )}
                        <p class={styles.cardText}>
                          <strong>{item.actor}</strong> {item.description}
                        </p>
                      </div>

                      <div class={styles.cardFooter}>
                        <div class={styles.footerLeft}>
                          <svg width="12" height="12" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                            <rect x="3" y="4" width="18" height="18" rx="2" ry="2" />
                            <line x1="16" y1="2" x2="16" y2="6" />
                            <line x1="8" y1="2" x2="8" y2="6" />
                            <line x1="3" y1="10" x2="21" y2="10" />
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

            {/* Botão flutuante — filtro de data dos logs */}
            <button
              class={styles.floatingCalendarBtn}
              onClick$={() => (isLogCalendarOpen.value = !isLogCalendarOpen.value)}
              title="Filtrar Logs por Data"
            >
              <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                <rect x="3" y="4" width="18" height="18" rx="2" ry="2" />
                <line x1="16" y1="2" x2="16" y2="6" />
                <line x1="8" y1="2" x2="8" y2="6" />
                <line x1="3" y1="10" x2="21" y2="10" />
              </svg>
              {logDateFilter.value && <span class={styles.activeFilterDot} />}
            </button>

            <CustomLogCalendar
              isOpen={isLogCalendarOpen.value}
              onClose$={() => (isLogCalendarOpen.value = false)}
              onClear$={async () => {
                logDateFilter.value = null;
                isLogCalendarOpen.value = false;
                await fetchHistory(activeCompanyFilter.value, dateFilter.value);
              }}
              onApply$={async (start, end) => {
                logDateFilter.value = { start, end };
                isLogCalendarOpen.value = false;
                await fetchHistory(activeCompanyFilter.value, { start, end });
              }}
            />
          </div>

          {/* Coluna Direita: KPIs + Tabela */}
          <div class={styles.rightColumn}>

            {/* KPIs */}
            <div class={styles.kpiGrid}>
              {KPI_CONFIG.map((kpi) => (
                <div class={styles.kpiCard} key={kpi.label}>
                  <div class={styles.kpiCardHeader}>{kpi.label}</div>
                  <div class={styles.kpiCardBody}>
                    <div class={styles.kpiIconWrapper} style={{ background: kpi.color }}>
                      <KpiIcon icon={kpi.icon} />
                    </div>
                    <span class={styles.kpiValue}>{countByStatuses(kpi.statuses)}</span>
                  </div>
                </div>
              ))}
            </div>

            {/* Tabela */}
            <div class={styles.tableSection}>
              <div class={styles.tabs}>
                {TABLE_TABS.map((tab) => (
                  <button
                    key={tab}
                    class={[styles.tabButton, activeTab.value === tab ? styles.activeTab : ""].join(" ")}
                    style={{
                      "--tab-color": getStatusColor(tab),
                      "--tab-border-color": getStatusColor(tab),
                      "--tab-bg-color": getStatusBgColor(tab),
                      "--tab-hover-bg-color": getStatusHoverBgColor(tab),
                    }}
                    onClick$={() => {
                      activeTab.value = tab;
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
                      <th>CRIADA EM</th>
                    </tr>
                  </thead>
                  <tbody>
                    {pagedData.value.length === 0 ? (
                      <tr>
                        <td colSpan={6} style={{ textAlign: "center", padding: "2rem" }}>
                          Nenhum dado encontrado para esta situação.
                        </td>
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
                              style={{
                                color: getStatusColor(row.status),
                                borderColor: getStatusColor(row.status),
                              }}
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

              {/* Paginação */}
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

      {/* Modais Globais */}
      <CompanyFilterModal
        isOpen={isCompanyModalOpen.value}
        activeFilter={activeCompanyFilter.value}
        onClose$={() => (isCompanyModalOpen.value = false)}
        onApply$={async (selectedCompany) => {
          isCompanyModalOpen.value = false;
          activeCompanyFilter.value = selectedCompany;
          currentPage.value = 1;
          await Promise.all([
            fetchTasksData(selectedCompany),
            fetchHistory(selectedCompany, logDateFilter.value || dateFilter.value),
          ]);
        }}
      />
      <DateFilterModal
        isOpen={isDateModalOpen.value}
        activeFilter={dateFilter.value}
        onClose$={() => (isDateModalOpen.value = false)}
        onApply$={async (start, end) => {
          const newGlobalDate = start || end ? { start, end } : null;
          dateFilter.value = newGlobalDate;
          currentPage.value = 1;
          isDateModalOpen.value = false;
          await fetchHistory(activeCompanyFilter.value, logDateFilter.value || newGlobalDate);
        }}
      />
    </div>
  );
});

export const head: DocumentHead = {
  title: "NatyTraining - Dashboard",
};