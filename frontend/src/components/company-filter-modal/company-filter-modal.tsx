import { component$, useSignal, useVisibleTask$, useTask$, type PropFunction, $ } from "@builder.io/qwik";
import styles from "./company-filter-modal.module.css";

const API_URL = "http://localhost:8080";

export interface Company {
  id: string;
  name: string;
}

export interface CompanyFilterModalProps {
  isOpen: boolean;
  activeFilter?: Company | null; 
  onClose$: PropFunction<() => void>;
  onApply$: PropFunction<(selectedCompany: Company | null) => void>; 
}

export default component$<CompanyFilterModalProps>(({ isOpen, activeFilter = null, onClose$, onApply$ }) => {
  const selectedCompany = useSignal<Company | null>(null); 
  const companies = useSignal<Company[]>([]);
  const isLoading = useSignal(true);
  const errorMsg = useSignal("");

  useTask$(({ track }) => {
    track(() => isOpen);
    if (isOpen) {
      selectedCompany.value = activeFilter;
    }
  });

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

  const handleApply = $(() => {
    onApply$(selectedCompany.value);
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
            <h2 class={styles.title}>Filtrar Empresa</h2>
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
          <h3 class={styles.sectionTitle}>Selecione a empresa</h3>
          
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

          {/* NOVO: Botão de limpar filtro (aparece apenas se houver empresa selecionada) */}
          {selectedCompany.value && (
            <button
              class={styles.btnLimpar}
              onClick$={() => {
                selectedCompany.value = null; // Reseta o estado interno
                onApply$(null);               // Passa null para o pai (Dashboard) disparar a busca completa
                onClose$();                   // Fecha o modal
              }}
            >
              <svg width="18" height="18" viewBox="0 0 24 24" xmlns="http://www.w3.org/2000/svg" class={styles.clearIcon}>
                <line x1="18" y1="6" x2="6" y2="18" stroke="currentColor" stroke-width="2" stroke-linecap="round" />
                <line x1="6" y1="6" x2="18" y2="18" stroke="currentColor" stroke-width="2" stroke-linecap="round" />
              </svg>
              <span class={styles.separator}>|</span>
              Limpar filtro
            </button>
          )}

        </div>
      </div>
    </div>
  );
});