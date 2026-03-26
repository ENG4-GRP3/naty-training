import { component$, useSignal } from "@builder.io/qwik";
import type { DocumentHead } from "@builder.io/qwik-city";
import { Navbar } from "../../components/navbar/navbar";
import styles from "./dashboard.module.css";

// MOCK DATA
const TIMELINE_DATA = [
  {
    date: "12 Março 2026",
    day: "12",
    title: "Task 1",
    subtitle: "Duolingo",
    status: "Concluída",
    statusColor: "#5edb32", // green
    description: "\"Task 1\" foi concluída",
    time: "10:59",
    responsible: "Gabriel Bayer"
  },
  {
    date: "11 Março 2026",
    day: "11",
    title: "Task 1",
    subtitle: "Duolingo",
    status: "Em ação",
    statusColor: "#8b5cf6", // purple
    description: "Etapa 1 e 2 → Concluídas",
    time: "10:58",
    responsible: "Gabriel Bayer"
  },
  {
    date: "10 Março 2026",
    day: "10",
    title: "Task 1",
    subtitle: "Duolingo",
    status: "Em ação",
    statusColor: "#8b5cf6", // purple
    description: "\"Task 1\" entrou em ação",
    time: "10:57",
    responsible: "Gabriel Bayer"
  },
  {
    date: "09 Março 2026",
    day: "09",
    title: "Task 1",
    subtitle: "Duolingo",
    status: "Agendado",
    statusColor: "#4baee8", // blue
    description: "\"Task 1\" foi agendada\nReunião para apresentação → 12/03/2026\nReunião final → 18/08/2026",
    time: "10:57",
    responsible: "Gabriel Bayer"
  },
  {
    date: "08 Março 2026",
    day: "08",
    title: "Task 1",
    subtitle: "Duolingo",
    status: "Pendente",
    statusColor: "#fca120", // orange
    description: "06/03/2026 → 12/03/2026",
    time: "",
    responsible: ""
  }
];

const TABLE_DATA = Array(6).fill({
  company: "Duolingo Br",
  user: "Gabriel Bayer Pinto",
  department: "Comercial",
  status: "Pendente",
  lastUpdate: "10/03/2026"
});

export default component$(() => {
  const isNavbarCollapsed = useSignal(false);
  const activeTab = useSignal("Todas");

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
              {TIMELINE_DATA.map((item, index) => (
                <div class={styles.timelineItem} key={index}>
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
                            <path d="M12 2C6.48 2 2 6.48 2 12s4.48 10 10 10 10-4.48 10-10S17.52 2 12 2zm0 18c-4.41 0-8-3.59-8-8s3.59-8 8-8 8 3.59 8 8-3.59 8-8 8zm-1-13h2v6h-2zm0 8h2v2h-2z"/>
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
                          <span>Data: {item.date.split(' ')[0]}/{item.date.split(' ')[1] === 'Março' ? '03' : '03'}/{item.date.split(' ')[2]}</span>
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
              ))}
            </div>
          </div>

          {/* Right Column: KPIs + Table */}
          <div class={styles.rightColumn}>
            {/* KPIs */}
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
                  <span class={styles.kpiValue}>10</span>
                </div>
              </div>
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
                  <span class={styles.kpiValue}>10</span>
                </div>
              </div>
              <div class={styles.kpiCard}>
                <div class={styles.kpiCardHeader}>Treinados</div>
                <div class={styles.kpiCardBody}>
                  <div class={styles.kpiIconWrapper} style={{ background: '#5edb32' }}>
                    <svg width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="white" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                      <path d="M22 11.08V12a10 10 0 1 1-5.93-9.14"></path>
                      <polyline points="22 4 12 14.01 9 11.01"></polyline>
                    </svg>
                  </div>
                  <span class={styles.kpiValue}>10</span>
                </div>
              </div>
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
                  <span class={styles.kpiValue}>10</span>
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
                    onClick$={() => activeTab.value = tab}
                  >
                    {tab}
                  </button>
                ))}
              </div>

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
                    {TABLE_DATA.map((row, idx) => (
                      <tr key={idx}>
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
                          <span class={styles.statusPill}>{row.status}</span>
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
                    ))}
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
