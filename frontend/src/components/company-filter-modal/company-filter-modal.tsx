import { component$, useSignal, useVisibleTask$, useTask$, type PropFunction, $ } from "@builder.io/qwik";
import styles from "./company-filter-modal.module.css";

const API_URL = "http://localhost:8080";

export interface Company {
  id: string;
  name: string;
}

export interface CompanyFilterModalProps {
  isOpen: boolean;
  activeFilters?: Company[]; // Deixei opcional para não quebrar sua Dashboard
  onClose$: PropFunction<() => void>;
  onApply$: PropFunction<(selectedCompanies: Company[]) => void>;
}

export default component$<CompanyFilterModalProps>(({ isOpen, activeFilters = [], onClose$, onApply$ }) => {
  const selectedCompanies = useSignal<Company[]>([]);
  const companies = useSignal<Company[]>([]);
  const isLoading = useSignal(true);
  const errorMsg = useSignal("");

  // Sincroniza o estado interno se houver algum filtro ativo passado pela prop
  useTask$(({ track }) => {
    track(() => isOpen);
    if (isOpen) {
      selectedCompanies.value = [...activeFilters];
    }
  });

  // Busca as empresas da API (Igual à sua página de Empresas)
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

      const data = await response.json();
      
      // Mapeia para o formato que o modal precisa (apenas ID e Nome)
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
    const isSelected = selectedCompanies.value.some(c => c.id === company.id);
    if (isSelected) {
      selectedCompanies.value = selectedCompanies.value.filter(c => c.id !== company.id);
    } else {
      selectedCompanies.value = [...selectedCompanies.value, company];
    }
  });

  const handleApply = $(() => {
    onApply$(selectedCompanies.value);
    onClose$();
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
            <h2 class={styles.title}>Filtrar Empresas</h2>
          </div>
          <div class={styles.headerRight}>
            <button class={styles.btnSalvar} onClick$={handleApply}>
              <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" class={styles.saveIcon}>
                <polyline points="20 6 9 17 4 12"></polyline>
              </svg>
              <span class={styles.separator}>|</span>
              <span>Aplicar</span>
            </button>
            <button class={styles.btnClose} onClick$={onClose$}>
              <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                <line x1="18" y1="6" x2="6" y2="18"></line>
                <line x1="6" y1="6" x2="18" y2="18"></line>
              </svg>
            </button>
          </div>
        </div>

        <div class={styles.formSection}>
          <h3 class={styles.sectionTitle}>Selecione as empresas</h3>
          
          {errorMsg.value && (
            <div style={{ color: "red", marginBottom: "1rem", fontSize: "0.9rem" }}>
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
                    type="checkbox" 
                    class={styles.checkboxInput}
                    checked={selectedCompanies.value.some(c => c.id === company.id)}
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