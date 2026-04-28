import { component$, useSignal, useVisibleTask$ } from "@builder.io/qwik";
import type { DocumentHead } from "@builder.io/qwik-city";
import { Navbar } from "../../components/navbar/navbar";
import styles from "./dashboard.module.css";

const API_URL = "http://localhost:8080";

// Interface para a Tabela Principal
interface DashboardTableRow {
  id: string;
  company: string;
  user: string;
  department: string;
  status: string;
  lastUpdate: string;
}

// Interface para a Timeline
interface TimelineRow {
  id: string;
  date: string;
  day: string;
  title: string;
  subtitle: string;
  status: string;
  statusColor: string;
  description: string;
  time: string;
  responsible: string;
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

export default component$(() => {
  const isNavbarCollapsed = useSignal(false);
  const activeTab = useSignal("Todas");

  // Estados de Integração
  const tableData = useSignal<DashboardTableRow[]>([]);
  const tasksData = useSignal<TimelineRow[]>([]);
  const isLoading = useSignal(true);
  const errorMsg = useSignal("");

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

      // Mapeia para a Tabela Principal
      tableData.value = taskJson.map((t: any) => {
        // Formatação de Data
        const rawDate = t.createdAt || t.created_at || new Date().toISOString();
        const dateObj = new Date(rawDate);
        const formattedDate = !isNaN(dateObj.getTime()) ? dateObj.toLocaleDateString('pt-BR') : rawDate;

        // Lógica à prova de balas para pegar Empresa, Usuário e Departamento
        const companyName = t.business?.name || (typeof t.business === 'string' ? t.business : "Empresa não informada");

        let usersName = "Não atribuído";
        if (t.users && t.users.length > 0) usersName = t.users.map((u: any) => u.name).join(', ');
        else if (t.responsible?.name) usersName = t.responsible.name;
        else if (typeof t.responsible === 'string') usersName = t.responsible;

        let deptsName = "Sem departamento";
        if (t.departments && t.departments.length > 0) deptsName = t.departments.map((d: any) => d.name).join(', ');
        else if (t.department?.name) deptsName = t.department.name;
        else if (typeof t.department === 'string') deptsName = t.department;

        return {
          id: t.id_task || Math.random().toString(),
          company: companyName,
          user: usersName,
          department: deptsName,
          status: t.status,
          lastUpdate: formattedDate
        };
      });

      // Mapeia para a Timeline
      tasksData.value = taskJson.map((t: any) => {
        const rawDate = t.createdAt || t.created_at || new Date().toISOString();
        const dateObj = new Date(rawDate);

        const isValidDate = !isNaN(dateObj.getTime());
        const day = isValidDate ? String(dateObj.getDate()).padStart(2, '0') : "00";
        const formattedDate = isValidDate ? dateObj.toLocaleDateString('pt-BR', { day: '2-digit', month: 'long', year: 'numeric' }) : rawDate;
        const time = isValidDate ? dateObj.toLocaleTimeString('pt-BR', { hour: '2-digit', minute: '2-digit' }) : "";

        // Lógica à prova de balas
        const companyName = t.business?.name || (typeof t.business === 'string' ? t.business : "Sem empresa");

        let responsibles = "Não atribuído";
        if (t.users && t.users.length > 0) responsibles = t.users.map((u: any) => u.name).join(', ');
        else if (t.responsible?.name) responsibles = t.responsible.name;
        else if (typeof t.responsible === 'string') responsibles = t.responsible;

        let stepsDesc = "Sem etapas definidas";
        if (t.steps && t.steps.length > 0) stepsDesc = t.steps.map((s: any) => s.name).join(' ➔ ');
        else if (t.step?.name) stepsDesc = t.step.name;
        else if (typeof t.step === 'string') stepsDesc = t.step;

        return {
          id: t.id_task || Math.random().toString(),
          date: formattedDate,
          day: day,
          title: t.name || "Task sem nome",
          subtitle: companyName,
          status: t.status || "Pendente",
          statusColor: getStatusColor(t.status),
          description: stepsDesc,
          time: time,
          responsible: responsibles
        };
      });

    } catch (e: any) {
      errorMsg.value = "Erro ao carregar dados: " + e.message;
    } finally {
      isLoading.value = false;
    }
  });

  const filteredData = () => {
    if (activeTab.value === "Todas") return tableData.value;

    const statusMap: Record<string, string[]> = {
      'Agendadas': ['agendado'],
      'Pendentes': ['pendente'],
      'Treinadas': ['concluido'],
      'Canceladas': ['cancelado']
    };

    const targetStatuses = statusMap[activeTab.value] || [];
    return tableData.value.filter(
      (row) => targetStatuses.includes(row.status?.toLowerCase())
    );
  };

  const countBySituation = (sits: string[]) =>
    tableData.value.filter((d) => sits.includes(d.status?.toLowerCase())).length;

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
          <button class={styles.filterButton}>
            <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
              <polygon points="22 3 2 3 10 12.46 10 19 14 21 14 12.46 22 3"></polygon>
            </svg>
            Filtrar
          </button>
          <button class={styles.filterButton}>
            <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
              <rect x="3" y="3" width="7" height="7"></rect>
              <rect x="14" y="3" width="7" height="7"></rect>
              <rect x="14" y="14" width="7" height="7"></rect>
              <rect x="3" y="14" width="7" height="7"></rect>
            </svg>
            Empresa
          </button>
        </div>

        {/* Content Layout */}
        <div class={styles.contentGrid}>

          {/* Left Column: Timeline */}
          <div class={styles.timelineContainer}>
            <div class={styles.timelineScroll}>
              {isLoading.value ? (
                <div style={{ padding: "1rem", color: "#666" }}>Carregando tasks...</div>
              ) : tasksData.value.length === 0 ? (
                <div style={{ padding: "1rem", color: "#666" }}>Nenhuma task encontrada.</div>
              ) : (
                tasksData.value.map((item, index) => (
                  <div class={styles.timelineItem} key={item.id || index}>
                    <div class={styles.timelineLine}></div>
                    <div class={styles.timelineMarker}>
                      <span class={styles.markerDay}>{item.day}</span>
                    </div>
                    <div class={styles.timelineCard}>
                      <div class={styles.cardHeader} style={{ background: item.statusColor }}>
                        <div class={styles.cardTitleArea}>
                          <span class={styles.cardTitle}>{item.title}</span>
                          <span class={styles.cardSubtitle}>
                            <svg width="12" height="12" viewBox="0 0 24 24" fill="currentColor" stroke="none" style={{ marginRight: '4px' }}>
                              <path d="M12 2C6.48 2 2 6.48 2 12s4.48 10 10 10 10-4.48 10-10S17.52 2 12 2zm0 18c-4.41 0-8-3.59-8-8s3.59-8 8-8 8 3.59 8 8-3.59 8-8 8zm-1-13h2v6h-2zm0 8h2v2h-2z" />
                            </svg>
                            {item.subtitle}
                          </span>
                        </div>
                        <span class={styles.statusBadge} style={{ color: item.statusColor }}>{item.status}</span>
                      </div>
                      <div class={styles.cardBody}>
                        {item.description.split('\n').map((line, i) => (
                          <p key={i} class={styles.cardText}>{line}</p>
                        ))}
                      </div>
                      {(item.time || item.responsible) && (
                        <div class={styles.cardFooter}>
                          <div class={styles.footerLeft}>
                            <svg width="12" height="12" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                              <rect x="3" y="4" width="18" height="18" rx="2" ry="2"></rect>
                              <line x1="16" y1="2" x2="16" y2="6"></line>
                              <line x1="8" y1="2" x2="8" y2="6"></line>
                              <line x1="3" y1="10" x2="21" y2="10"></line>
                            </svg>
                            <span>Data: {item.date}</span>
                            <br />
                            <svg width="12" height="12" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                              <path d="M20 21v-2a4 4 0 0 0-4-4H8a4 4 0 0 0-4 4v2"></path>
                              <circle cx="12" cy="7" r="4"></circle>
                            </svg>
                            <span>Responsável: {item.responsible}</span>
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
                    {isLoading.value ? "..." : countBySituation(['agendado', 'ativo'])}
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

              {/*
              <div class={styles.kpiCard}>
                <div class={styles.kpiCardHeader}>Em treinamento</div>
                <div class={styles.kpiCardBody}>
                  <div class={styles.kpiIconWrapper} style={{ background: '#fca120' }}>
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
              */}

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
                    {isLoading.value ? "..." : countBySituation(['treinado', 'concluido'])}
                  </span>
                </div>
              </div>

              {/* Cancelados */}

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
            </div>

            {/* Table Area */}
            <div class={styles.tableSection}>
              <div class={styles.tabs}>
                {['Todas', 'Agendadas', 'Pendentes', 'Treinadas', 'Canceladas'].map(tab => (
                  <button
                    key={tab}
                    class={[styles.tabButton, activeTab.value === tab ? styles.activeTab : '']}
                    style={{
                      // Chamando a função para definir a cor dinamicamente
                      borderColor: activeTab.value === tab ? getStatusColor(tab) : 'transparent',
                      color: activeTab.value === tab ? getStatusColor(tab) : '#333'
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
                      <th>EMPRESA</th>
                      <th>USUÁRIO</th>
                      <th>DEPARTAMENTO</th>
                      <th>SITUAÇÃO</th>
                      <th>ÚLTIMA ATUALIZAÇÃO</th>
                      <th>AÇÕES</th>
                    </tr>
                  </thead>
                  <tbody>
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
                          <td>
                            <div class={styles.companyCell}>
                              <div class={styles.companyLogo}>
                                <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="#5edb32" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                                  <path d="M12 2a10 10 0 0 1 10 10 10 10 0 0 1-10 10 10 10 0 0 1-10-10A10 10 0 0 1 12 2z"></path>
                                  <circle cx="9" cy="10" r="1.5" fill="#5edb32"></circle>
                                  <circle cx="15" cy="10" r="1.5" fill="#5edb32"></circle>
                                  <path d="M10 15h4"></path>
                                </svg>
                              </div>
                              {row.company}
                            </div>
                          </td>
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
                          <td>
                            <div class={styles.actionCell}>
                              <button class={styles.actionBtn}>
                                <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="#8b5cf6" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                                  <path d="M11 4H4a2 2 0 0 0-2 2v14a2 2 0 0 0 2 2h14a2 2 0 0 0 2-2v-7"></path>
                                  <path d="M18.5 2.5a2.121 2.121 0 0 1 3 3L12 15l-4 1 1-4 9.5-9.5z"></path>
                                </svg>
                              </button>
                              <button class={styles.actionBtn}>
                                <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="#ed5556" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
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
    </div>
  );
});

export const head: DocumentHead = {
  title: "NatyTraining - Dashboard",
};