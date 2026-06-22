import { component$, useSignal, useVisibleTask$, useTask$, type PropFunction, $ } from "@builder.io/qwik";
import styles from "./company-filter-modal.module.css";
import { apiFetch, API_URL } from "../../utils/api";

export interface Company {
  id: string;
  name: string;
}

export interface CompanyFilterModalProps {
  isOpen: boolean;
  activeFilter?: Company | null; 
  onClose$: PropFunction<() => void>;
  onApply$: PropFunction<(selectedCompany: Company | null) => void | Promise<void>>; 
}

export default component$<CompanyFilterModalProps>(({ isOpen, activeFilter = null, onClose$, onApply$ }) => {
  const selectedCompany = useSignal<Company | null>(null); 
  const companies = useSignal<Company[]>([]);
  const isLoading = useSignal(true);
  const errorMsg = useSignal("");
  const isApplying = useSignal(false);

  useTask$(({ track }) => {
    track(() => isOpen);
    if (isOpen) {
      selectedCompany.value = activeFilter;
      isApplying.value = false;
    }
  });

  useVisibleTask$(async () => {
    try {
      const response = await apiFetch(`${API_URL}/business`, {
        headers: { "Content-Type": "application/json" },
      });

      if (!response.ok) throw new Error(`Erro ${response.status}`);

      const data = await response.json();
      
      companies.value = data.map((b: any) => ({
        id: b.id,
        name: b.name
      }));

    } catch (e: any) {
      errorMsg.value = "Erro ao carregar empresas: " + e.message;
    } finally {
      isLoading.value = false;
    }
  });

  const toggleCompany = $((company: Company) => {
    if (selectedCompany.value?.id === company.id) {
      selectedCompany.value = null;
    } else {
      selectedCompany.value = company;
    }
  });

  const handleApply = $(async () => {
    isApplying.value = true;
    try {
      await onApply$(selectedCompany.value);
    } finally {
      isApplying.value = false;
      onClose$();
    }
  });

  const handleClear = $(() => {
    selectedCompany.value = null;
    onApply$(null);
  });

  if (!isOpen) return null;

  return (
    <div class={styles.overlay}>
      <div class={styles.modal}>
        <div class={styles.header}>
          <div class={styles.headerLeft}>
            <div class={styles.iconWrapper}>
              <svg viewBox="0 0 24 24" fill="none" width="28" height="28" stroke="white" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                <polygon points="22 3 2 3 10 12.46 10 19 14 21 14 12.46 22 3"></polygon>
              </svg>
            </div>
            <h2 class={styles.title}>Filtrar Empresa</h2>
          </div>
          <div class={styles.headerRight}>
            
            <button class={styles.btnSalvar} onClick$={handleApply} disabled={isApplying.value}>
              {isApplying.value ? (
                <div class={styles.spinner}></div>
              ) : (
                <>
                  <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" class={styles.saveIcon}>
                    <polyline points="20 6 9 17 4 12"></polyline>
                  </svg>
                  <span class={styles.btnSalvarText}>Aplicar</span>
                </>
              )}
            </button>

            <button class={styles.btnClose} onClick$={onClose$} disabled={isApplying.value}>
              <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                <line x1="18" y1="6" x2="6" y2="18"></line>
                <line x1="6" y1="6" x2="18" y2="18"></line>
              </svg>
            </button>
          </div>
        </div>

        <div class={styles.formSection}>
          <div class={styles.sectionHeader}>
            <h3 class={styles.sectionTitle}>Selecione a empresa</h3>
            
            {selectedCompany.value && (
              <div class={styles.selectedCompanyBadge}>
                <span class={styles.selectedCompanyText}>
                  {selectedCompany.value.name}
                </span>
                <button class={styles.clearBadgeBtn} onClick$={handleClear} title="Limpar seleção">
                  <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                    <line x1="18" y1="6" x2="6" y2="18"></line>
                    <line x1="6" y1="6" x2="18" y2="18"></line>
                  </svg>
                </button>
              </div>
            )}
          </div>
          
          {errorMsg.value && (
            <div style={{ color: "red", marginBottom: "1rem", fontSize: "0.9rem", textAlign: "center" }}>
              {errorMsg.value}
            </div>
          )}

          <div class={styles.checkboxList}>
            {isLoading.value ? (
              <p style={{ color: "#666", padding: "10px" }}>Carregando empresas...</p>
            ) : companies.value.length === 0 ? (
              <p style={{ color: "#666", padding: "10px" }}>Nenhuma empresa encontrada.</p>
            ) : (
              companies.value.map((company) => (
                <label key={company.id} class={styles.checkboxItem}>
                  <input 
                    type="radio"
                    name="companySelection"
                    class={styles.checkboxInput}
                    checked={selectedCompany.value?.id === company.id}
                    onChange$={() => toggleCompany(company)}
                  />
                  <span class={styles.checkboxLabel}>{company.name}</span>
                </label>
              ))
            )}
          </div>
        </div>
      </div>
    </div>
  );
});