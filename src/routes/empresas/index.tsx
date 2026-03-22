import { component$, useSignal } from "@builder.io/qwik";
import type { DocumentHead } from "@builder.io/qwik-city";
import { AddCompanyModal } from "../../components/sysadmin/add-company-modal";
import { Navbar } from "../../components/navbar/navbar";
import styles from "./empresas.module.css";

{/*Client Management Dashboard, only to be accessed by SYSTEM_ADMIN users*/}

export default component$(() => {
  const isModalOpen = useSignal(false);
  const isNavbarCollapsed = useSignal(false);

  return (
    <div class={[styles.layoutWrapper, isNavbarCollapsed.value ? styles.collapsedLayout : ""]}>
      <Navbar 
        isCollapsed={isNavbarCollapsed.value} 
        onToggle$={() => isNavbarCollapsed.value = !isNavbarCollapsed.value} 
      />
      <div class={styles.empresasContainer}>
        <header class={styles.header}>
          <div class={styles.menuIcon} onClick$={() => isNavbarCollapsed.value = !isNavbarCollapsed.value}>
            <svg width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
              <line x1="3" y1="12" x2="21" y2="12"></line>
              <line x1="3" y1="6" x2="21" y2="6"></line>
              <line x1="3" y1="18" x2="21" y2="18"></line>
            </svg>
          </div>
          <h1 class={styles.headerTitle}>Empresas</h1>
        </header>

        <main class={styles.content}>
        <div class={styles.kpiCards}>
          {/* Blue Card */}
          <div class={`${styles.kpiCard} ${styles.kpiCardBlue}`}>
            <div class={styles.kpiTitle}>Total de Empresas</div>
            <div class={styles.kpiValueRow}>
              <div class={styles.kpiIconWrapper}>
                <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                  <rect x="4" y="2" width="16" height="20" rx="2" ry="2"></rect>
                  <path d="M9 22v-4h6v4"></path>
                  <path d="M8 6h.01"></path>
                  <path d="M16 6h.01"></path>
                  <path d="M12 6h.01"></path>
                  <path d="M12 10h.01"></path>
                  <path d="M12 14h.01"></path>
                  <path d="M16 10h.01"></path>
                  <path d="M16 14h.01"></path>
                  <path d="M8 10h.01"></path>
                  <path d="M8 14h.01"></path>
                </svg>
              </div>
              <p class={styles.kpiValue}>10</p>
            </div>
          </div>

          {/* Orange Card */}
          <div class={`${styles.kpiCard} ${styles.kpiCardOrange}`}>
            <div class={styles.kpiTitle}>Empresas Ativas</div>
            <div class={styles.kpiValueRow}>
              <div class={styles.kpiIconWrapper}>
                <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                  <path d="M22 11.08V12a10 10 0 1 1-5.93-9.14"></path>
                  <polyline points="22 4 12 14.01 9 11.01"></polyline>
                </svg>
              </div>
              <p class={styles.kpiValue}>10</p>
            </div>
          </div>

          {/* Green Card */}
          <div class={`${styles.kpiCard} ${styles.kpiCardGreen}`}>
            <div class={styles.kpiTitle}>Novas Empresas (Mês)</div>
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
              <p class={styles.kpiValue}>10</p>
            </div>
          </div>

          {/* Red Card */}
          <div class={`${styles.kpiCard} ${styles.kpiCardRed}`}>
            <div class={styles.kpiTitle}>Empresas Pendentes</div>
            <div class={styles.kpiValueRow}>
              <div class={styles.kpiIconWrapper}>
                <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                  <circle cx="12" cy="12" r="10"></circle>
                  <line x1="12" y1="8" x2="12" y2="12"></line>
                  <line x1="12" y1="16" x2="12.01" y2="16"></line>
                </svg>
              </div>
              <p class={styles.kpiValue}>10</p>
            </div>
          </div>
        </div>

        <div class={styles.toolbar}>
          <div class={styles.toolbarLeft}>
            <input type="text" class={styles.searchInput} placeholder="Pesquisar..." />
            <button class={styles.newButton} onClick$={() => isModalOpen.value = true}>
              <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                <line x1="12" y1="5" x2="12" y2="19"></line>
                <line x1="5" y1="12" x2="19" y2="12"></line>
              </svg>
              Novo
            </button>
          </div>
          <div class={styles.toolbarRight}>
            <button class={`${styles.filterPill} ${styles.filterAll}`}>Todas</button>
            <button class={`${styles.filterPill} ${styles.filterAtiva}`}>Ativas</button>
            <button class={`${styles.filterPill} ${styles.filterInativa}`}>Inativas</button>
            <button class={`${styles.filterPill} ${styles.filterPendente}`}>Pendentes</button>
          </div>
        </div>

        <div class={styles.tableContainer}>
          <table class={styles.companiesTable}>
            <thead>
              <tr>
                <th>EMPRESA</th>
                <th>CNPJ</th>
                <th>ENDEREÇO</th>
                <th>RESPONSÁVEL</th>
                <th>AÇÕES</th>
              </tr>
            </thead>
            <tbody>
              <tr>
                <td>
                  <div class={styles.companyCell}>
                    <div class={styles.companyLogo}>
                      {/* TODO: remove sample client */}
                      <svg width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="#5edb32" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                        <path d="M12 2a10 10 0 0 1 10 10 10 10 0 0 1-10 10 10 10 0 0 1-10-10A10 10 0 0 1 12 2z"></path>
                        <circle cx="9" cy="10" r="1.5" fill="#5edb32"></circle>
                        <circle cx="15" cy="10" r="1.5" fill="#5edb32"></circle>
                        <path d="M10 15h4"></path>
                      </svg>
                    </div>
                    Duolingo Br
                  </div>
                </td>
                <td>15.120.464/0001-09</td>
                <td>Rua Exemplo, 123</td>
                <td>João Silva</td>
                <td>
                  <div class={styles.actionCell}>
                    <svg class={`${styles.actionIcon} ${styles.edit}`} width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                      <path d="M11 4H4a2 2 0 0 0-2 2v14a2 2 0 0 0 2 2h14a2 2 0 0 0 2-2v-7"></path>
                      <path d="M18.5 2.5a2.121 2.121 0 0 1 3 3L12 15l-4 1 1-4 9.5-9.5z"></path>
                    </svg>
                    <svg class={`${styles.actionIcon} ${styles.delete}`} width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                      <polyline points="3 6 5 6 21 6"></polyline>
                      <path d="M19 6v14a2 2 0 0 1-2 2H7a2 2 0 0 1-2-2V6m3 0V4a2 2 0 0 1 2-2h4a2 2 0 0 1 2 2v2"></path>
                      <line x1="10" y1="11" x2="10" y2="17"></line>
                      <line x1="14" y1="11" x2="14" y2="17"></line>
                    </svg>
                  </div>
                </td>
              </tr>
            </tbody>
          </table>
        </div>

        <AddCompanyModal 
          isOpen={isModalOpen.value} 
          onClose$={() => isModalOpen.value = false} 
        />
      </main>
      </div>
    </div>
  );
});

export const head: DocumentHead = {
  title: "NatyTraining - Empresas",
};
