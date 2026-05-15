import { component$, useSignal, useVisibleTask$ } from "@builder.io/qwik";
import type { DocumentHead } from "@builder.io/qwik-city";
import { Navbar } from "../../../components/navbar/navbar";
import styles from "./dashboard.module.css";
// IMPORTANDO OS MODAIS
import CompanyFilterModal from "../../../components/company-filter-modal/company-filter-modal";
import DateFilterModal from "../../../components/date-filter-modal/date-filter-modal";

const API_URL = "http://localhost:8080";

// Interface unificada para a Timeline e para a Tabela
interface DashboardTask {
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

// Função auxiliar para definir a cor do status
const getStatusColor = (status: string) => {
  const s = status?.toLowerCase() || "";
  if (s.includes("todas")) return "#0800ff";
  if (s.includes("concluido") || s.includes("treinadas")) return "#5edb32"; // verde
  if (s.includes("em treinamento")) return "#8b5cf6"; // roxo
  if (s.includes("agendado") || s.includes("agendadas")) return "#4baee8"; // azul
  if (s.includes("pendente")) return "#fca120"; // laranja
  if (s.includes("cancelado") || s.includes("canceladas")) return "#fc202b";
  return "#718096"; // Pedir para alterar Enum(Cancelado)
};

// Função para obter uma versão mais clara/transparente da cor do status para o background
const getStatusBgColor = (status: string) => {
  const baseColor = getStatusColor(status);
  // Usando hex com 10% de opacidade para um tom de fundo claro
  return `${baseColor}1A`;
};

// Função para obter uma versão ligeiramente mais escura/transparente para o hover em abas ativas
const getStatusHoverBgColor = (status: string) => {
  const baseColor = getStatusColor(status);
  // Usando hex com 15% de opacidade
  return `${baseColor}26`;
};

export default component$(() => {
  const isNavbarCollapsed = useSignal(false);
  const activeTab = useSignal("Todas");

  // ESTADOS PARA ABRIR/FECHAR OS MODAIS
  const isCompanyModalOpen = useSignal(false);
  const isDateModalOpen = useSignal(false);

  // Estados de Integração
  const tasksData = useSignal<DashboardTask[]>([]);
  const isLoading = useSignal(true);
  const errorMsg = useSignal("");

  const dateFilter = useSignal<{ start: string; end: string } | null>(null);

  useVisibleTask$(async () => {
    try {
      const token = localStorage.getItem("accessToken") ?? sessionStorage.getItem("accessToken");
      const headers = {
        "Content-Type": "application/json",
        ...(token ? { Authorization: `Bearer ${token}` } : {}),
      };

      // Chamamos apenas /task, pois ela conecta Business, User e Department pelo modelo ER
      const taskRes = await fetch(`${API_URL}/task`, { headers });

      if (!taskRes.ok) {
        throw new Error(`Erro na API: HTTP ${taskRes.status}`);
      }

      const taskJson = await taskRes.json();

      // Mapeia uma única vez os dados para serem usados tanto na Tabela quanto na Timeline
      tasksData.value = taskJson.map((t: any) => {
        const rawDate = t.createdAt || new Date().toISOString();
        const dateObj = new Date(rawDate);
        const isValidDate = !isNaN(dateObj.getTime());

        const shortDate = isValidDate ? dateObj.toLocaleDateString('pt-BR') : rawDate;
        const longDate = isValidDate ? dateObj.toLocaleDateString('pt-BR', { day: '2-digit', month: 'long', year: 'numeric' }) : rawDate;
        const day = isValidDate ? String(dateObj.getDate()).padStart(2, '0') : "00";
        const time = isValidDate ? dateObj.toLocaleTimeString('pt-BR', { hour: '2-digit', minute: '2-digit' }) : "";

        return {
          id: t.id || Math.random().toString(),
          name: t.name || "Task sem nome",
          company: t.business || "Empresa não informada",
          user: t.responsible || "Não atribuído",
          department: t.department || "Sem departamento",
          status: t.status || "Pendente",
          statusColor: getStatusColor(t.status),
          lastUpdate: shortDate,
          dateLong: longDate,
          day: day,
          time: time,
          description: t.step || "",
        };
      });

    } catch (e: any) {
      errorMsg.value = "Erro ao carregar dados: " + e.message;
    } finally {
      isLoading.value = false;
    }
  });

  // Atualize filteredData() para incluir o filtro de datas:
  const filteredData = () => {
    let data = tasksData.value;

    // Filtro por aba/status
    if (activeTab.value !== "Todas") {
      const statusMap: Record<string, string[]> = {
        'Agendadas': ['agendado'],
        'Pendentes': ['pendente'],
        'Em treinamento': ['em treinamento'],
        'Treinadas': ['concluido'],
        'Canceladas': ['cancelado'],
      };
      const targets = statusMap[activeTab.value] || [];
      data = data.filter(row => targets.includes(row.status?.toLowerCase()));
    }

    // Filtro por data
    if (dateFilter.value?.start || dateFilter.value?.end) {
      data = data.filter(row => {
        // Converte dateLong (ex: "13 de maio de 2025") de volta para Date
        const rowDate = new Date(row.lastUpdate.split("/").reverse().join("-"));
        if (isNaN(rowDate.getTime())) return true;

        const start = dateFilter.value?.start ? new Date(dateFilter.value.start) : null;
        const end = dateFilter.value?.end ? new Date(dateFilter.value.end) : null;

        if (start && rowDate < start) return false;
        if (end && rowDate > end) return false;
        return true;
      });
    }

    return data;
  };

  const countBySituation = (sits: string[]) =>
    tasksData.value.filter((d) => sits.includes(d.status?.toLowerCase())).length;

  return (
    <div class={[styles.layoutWrapper, isNavbarCollapsed.value ? styles.collapsedLayout : ""]}>
      <Navbar
        isCollapsed={isNavbarCollapsed.value}
        onToggle$={() => isNavbarCollapsed.value = !isNavbarCollapsed.value}
      />
      <div class={styles.mainContainer}>
        {/* Header */}
        <header class={styles.header}>
          <div class={styles.headerLeft}>
            <div class={styles.menuIcon} onClick$={() => isNavbarCollapsed.value = !isNavbarCollapsed.value}>
              <svg width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                <line x1="3" y1="12" x2="21" y2="12"></line>
                <line x1="3" y1="6" x2="21" y2="6"></line>
                <line x1="3" y1="18" x2="21" y2="18"></line>
              </svg>
            </div>
            <h1 class={styles.headerTitle}>Dashboard</h1>
          </div>
        </header>

        {/* Filters */}
        <div class={styles.topFilters}>
          {/* BOTÃO PARA ABRIR MODAL DE DATAS */}
          <button
            class={[styles.filterButton, dateFilter.value ? styles.filterButtonActive : ""].join(" ")}
            onClick$={() => isDateModalOpen.value = true}
          >
            <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
              <polygon points="22 3 2 3 10 12.46 10 19 14 21 14 12.46 22 3"></polygon>
            </svg>
            Filtrar Datas {dateFilter.value ? "●" : ""}
          </button>

          {/* BOTÃO PARA ABRIR MODAL DE EMPRESAS */}
          <button class={styles.filterButton} onClick$={() => isCompanyModalOpen.value = true}>
            <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
              <rect x="3" y="3" width="7" height="7"></rect>
              <rect x="14" y="3" width="7" height="7"></rect>
              <rect x="14" y="14" width="7" height="7"></rect>
              <rect x="3" y="14" width="7" height="7"></rect>
            </svg>
            Filtrar Empresas
          </button>
        </div>

        {/* Content Layout */}
        <div class={styles.contentGrid}>

          {/* Left Column: Timeline */}
          <div class={styles.timelineContainer}>
            <div class={styles.timelineScroll}>
              {isLoading.value ? (
                <div style={{ padding: "1rem", color: "#666" }}>Carregando tasks...</div>
              ) : filteredData().length === 0 ? (
                <div style={{ padding: "1rem", color: "#666" }}>Nenhuma task encontrada para este filtro.</div>
              ) : (
                filteredData().map((item, index) => (
                  <div class={styles.timelineItem} key={item.id || index}>
                    <div class={styles.timelineLine}></div>
                    <div class={styles.timelineMarker}>
                      <span class={styles.markerDay}>{item.day}</span>
                    </div>
                    <div class={styles.timelineCard}>
                      <div class={styles.cardHeader} style={{ background: item.statusColor }}>
                        <div class={styles.cardTitleArea}>
                          <span class={styles.cardTitle}>{item.name}</span>
                          <span class={styles.cardSubtitle}>
                            <svg width="12" height="12" viewBox="0 0 24 24" fill="currentColor" stroke="none" style={{ marginRight: '4px' }}>
                              <path d="M12 2C6.48 2 2 6.48 2 12s4.48 10 10 10 10-4.48 10-10S17.52 2 12 2zm0 18c-4.41 0-8-3.59-8-8s3.59-8 8-8 8 3.59 8 8-3.59 8-8 8zm-1-13h2v6h-2zm0 8h2v2h-2z" />
                            </svg>
                            {item.company}
                          </span>
                        </div>
                        <span class={styles.statusBadge} style={{ color: item.statusColor }}>{item.status}</span>
                      </div>
                      <div class={styles.cardBody}>
                        {item.description
                          ? item.description.split("|").filter(Boolean).map((piece, i) => {
                            const idx = piece.indexOf("::");
                            const done = piece.slice(0, idx) === "1";
                            const name = idx === -1 ? piece : piece.slice(idx + 2);
                            return (
                              <p key={i} class={styles.cardText} style={{ display: "flex", alignItems: "center", gap: "6px" }}>
                                <span style={{
                                  display: "inline-flex",
                                  alignItems: "center",
                                  justifyContent: "center",
                                  width: "16px",
                                  height: "16px",
                                  borderRadius: "4px",
                                  border: done ? "none" : "1.5px solid #cbd5e0",
                                  background: done ? "#5edb32" : "transparent",
                                  flexShrink: 0,
                                }}>
                                  {done && (
                                    <svg width="10" height="10" viewBox="0 0 12 12" fill="none">
                                      <path d="M2 6l3 3 5-5" stroke="white" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" />
                                    </svg>
                                  )}
                                </span>
                                <span style={{ textDecoration: done ? "line-through" : "none", color: done ? "#94a3b8" : "#475569" }}>
                                  {name}
                                </span>
                              </p>
                            );
                          })
                          : <p class={styles.cardText} style={{ color: "#a3aed0" }}>Sem etapas definidas.</p>
                        }
                      </div>
                      {(item.time || item.user) && (
                        <div class={styles.cardFooter}>
                          <div class={styles.footerLeft}>
                            <svg width="12" height="12" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                              <rect x="3" y="4" width="18" height="18" rx="2" ry="2"></rect>
                              <line x1="16" y1="2" x2="16" y2="6"></line>
                              <line x1="8" y1="2" x2="8" y2="6"></line>
                              <line x1="3" y1="10" x2="21" y2="10"></line>
                            </svg>
                            <span>Data: {item.dateLong}</span>
                            <br />
                            <svg width="12" height="12" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                              <path d="M20 21v-2a4 4 0 0 0-4-4H8a4 4 0 0 0-4 4v2"></path>
                              <circle cx="12" cy="7" r="4"></circle>
                            </svg>
                            <span>Responsável: {item.user}</span>
                          </div>
                          <div class={styles.footerRight}>
                            {item.time}
                          </div>
                        </div>
                      )}
                    </div>
                  </div>
                ))
              )}
            </div>
          </div>

          {/* Right Column: KPIs + Table */}
          <div class={styles.rightColumn}>

            {/* KPIs */}

            {/* Agendados */}

            <div class={styles.kpiGrid}>
              <div class={styles.kpiCard}>
                <div class={styles.kpiCardHeader}>Agendados</div>
                <div class={styles.kpiCardBody}>
                  <div class={styles.kpiIconWrapper} style={{ background: '#4baee8' }}>
                    <svg width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="white" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                      <circle cx="12" cy="12" r="10"></circle>
                      <polyline points="12 6 12 12 16 14"></polyline>
                    </svg>
                  </div>
                  <span class={styles.kpiValue}>
                    {isLoading.value ? "..." : countBySituation(['agendado'])}
                  </span>
                </div>
              </div>

              {/* Pendentes */}

              <div class={styles.kpiCard}>
                <div class={styles.kpiCardHeader}>Pendentes</div>
                <div class={styles.kpiCardBody}>
                  <div class={styles.kpiIconWrapper} style={{ background: '#fca120' }}>
                    <svg width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="white" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                      <circle cx="12" cy="12" r="10"></circle>
                      <line x1="12" y1="8" x2="12" y2="12"></line>
                      <line x1="12" y1="16" x2="12.01" y2="16"></line>
                    </svg>
                  </div>
                  <span class={styles.kpiValue}>
                    {isLoading.value ? "..." : countBySituation(['pendente'])}
                  </span>
                </div>
              </div>

              {/* Em treinamento */}


              <div class={styles.kpiCard}>
                <div class={styles.kpiCardHeader}>Em treinamento</div>
                <div class={styles.kpiCardBody}>
                  <div class={styles.kpiIconWrapper} style={{ background: '#8b5cf6' }}>
                    <svg width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="white" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                      <circle cx="12" cy="12" r="10"></circle>
                      <line x1="12" y1="8" x2="12" y2="12"></line>
                      <line x1="12" y1="16" x2="12.01" y2="16"></line>
                    </svg>
                  </div>
                  <span class={styles.kpiValue}>
                    {isLoading.value ? "..." : countBySituation(['em treinamento'])}
                  </span>
                </div>
              </div>


              {/* Treinados */}

              <div class={styles.kpiCard}>
                <div class={styles.kpiCardHeader}>Treinados</div>
                <div class={styles.kpiCardBody}>
                  <div class={styles.kpiIconWrapper} style={{ background: '#5edb32' }}>
                    <svg width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="white" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                      <path d="M22 11.08V12a10 10 0 1 1-5.93-9.14"></path>
                      <polyline points="22 4 12 14.01 9 11.01"></polyline>
                    </svg>
                  </div>
                  <span class={styles.kpiValue}>
                    {isLoading.value ? "..." : countBySituation(['concluido'])}
                  </span>
                </div>
              </div>

              {/* Cancelados 

              <div class={styles.kpiCard}>
                <div class={styles.kpiCardHeader}>Cancelados</div>
                <div class={styles.kpiCardBody}>
                  <div class={styles.kpiIconWrapper} style={{ background: '#ed5556' }}>
                    <svg width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="white" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                      <circle cx="12" cy="12" r="10"></circle>
                      <line x1="15" y1="9" x2="9" y2="15"></line>
                      <line x1="9" y1="9" x2="15" y2="15"></line>
                    </svg>
                  </div>
                  <span class={styles.kpiValue}>
                    {isLoading.value ? "..." : countBySituation(['cancelado', 'desativado'])}
                  </span>
                </div>
              </div>
            </div> */}

            </div>

            {/* Table Area */}

            <div class={styles.tableSection}>
              <div class={styles.tabs}>
                {['Todas', 'Agendadas', 'Pendentes', 'Em treinamento', 'Treinadas', 'Canceladas'].map(tab => (
                  <button
                    key={tab}
                    class={[styles.tabButton, activeTab.value === tab ? styles.activeTab : '']}
                    style={{
                      // Definindo variáveis CSS para cores dinâmicas
                      '--tab-color': getStatusColor(tab),
                      '--tab-border-color': getStatusColor(tab),
                      '--tab-bg-color': getStatusBgColor(tab),
                      '--tab-hover-bg-color': getStatusHoverBgColor(tab),
                    }}
                    onClick$={() => activeTab.value = tab}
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
                  <tbody class={styles.tableTaskScroll}>
                    {isLoading.value ? (
                      <tr>
                        <td colSpan={6} style={{ textAlign: "center", padding: "2rem" }}>
                          Carregando...
                        </td>
                      </tr>
                    ) : filteredData().length === 0 ? (
                      <tr>
                        <td colSpan={6} style={{ textAlign: "center", padding: "2rem" }}>
                          Nenhum dado encontrado para esta situação.
                        </td>
                      </tr>
                    ) : (
                      filteredData().map((row, idx) => (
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
                                borderColor: getStatusColor(row.status)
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

              {/* Pagination Placeholder */}
              <div class={styles.pagination}>
                <button class={styles.pageBtnActive}>1</button>
                <button class={styles.pageBtn}>2</button>
                <button class={styles.pageBtn}>3</button>
                <span class={styles.pageEllipsis}>...</span>
                <button class={styles.pageBtn}>8</button>
                <button class={styles.pageBtn}>9</button>
                <button class={styles.pageBtn}>10</button>
              </div>
            </div>
          </div>
        </div>
      </div>

      {/* RENDERIZANDO OS MODAIS */}
      <CompanyFilterModal
        isOpen={isCompanyModalOpen.value}
        onClose$={() => isCompanyModalOpen.value = false}
        onApply$={() => { isCompanyModalOpen.value = false; }}
      />

      <DateFilterModal
        isOpen={isDateModalOpen.value}
        activeFilter={dateFilter.value}
        onClose$={() => isDateModalOpen.value = false}
        onApply$={(start, end) => {
          dateFilter.value = start || end ? { start, end } : null;
          isDateModalOpen.value = false;
        }}
      />

    </div>
  );
});

export const head: DocumentHead = {
  title: "NatyTraining - Dashboard",
};