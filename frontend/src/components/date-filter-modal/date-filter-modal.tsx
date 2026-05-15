import { component$, useSignal, useTask$, type PropFunction, $ } from "@builder.io/qwik";
import styles from "./date-filter-modal.module.css";

export interface DateFilterModalProps {
  isOpen: boolean;
  activeFilter?: { start: string; end: string } | null; // Opcional
  onClose$: PropFunction<() => void>;
  onApply$: PropFunction<(startDate: string, endDate: string) => void>;
}

export default component$<DateFilterModalProps>(({ isOpen, activeFilter, onClose$, onApply$ }) => {
  const startDate = useSignal("");
  const endDate = useSignal("");
  const errorMsg = useSignal("");

  useTask$(({ track }) => {
    track(() => isOpen);
    if (isOpen) {
      startDate.value = activeFilter?.start || "";
      endDate.value = activeFilter?.end || "";
      errorMsg.value = "";
    }
  });

  const handleApply = $(() => {
    if (startDate.value && endDate.value && startDate.value > endDate.value) {
      errorMsg.value = "A data final não pode ser anterior à data inicial.";
      return;
    }
    errorMsg.value = "";
    onApply$(startDate.value, endDate.value);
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
                <rect x="3" y="4" width="18" height="18" rx="2" ry="2"></rect>
                <line x1="16" y1="2" x2="16" y2="6"></line>
                <line x1="8" y1="2" x2="8" y2="6"></line>
                <line x1="3" y1="10" x2="21" y2="10"></line>
              </svg>
            </div>
            <h2 class={styles.title}>Filtrar Período</h2>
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
          <h3 class={styles.sectionTitle}>Selecione o intervalo de datas</h3>

          {errorMsg.value && (
            <div style={{ color: "red", marginBottom: "1rem", fontSize: "0.9rem" }}>
              {errorMsg.value}
            </div>
          )}

          <div class={styles.dateRow}>
            <div class={styles.inputWrapper}>
              <label style={{ display: "block", marginBottom: "8px", fontSize: "14px", color: "#555" }}>De:</label>
              <input
                type="date"
                class={styles.inputField}
                bind:value={startDate}
              />
            </div>
            <div class={styles.inputWrapper}>
              <label style={{ display: "block", marginBottom: "8px", fontSize: "14px", color: "#555" }}>Até:</label>
              <input
                type="date"
                class={styles.inputField}
                bind:value={endDate}
              />
            </div>
          </div>
          {(startDate.value || endDate.value) && (
            <button
              class={styles.btnLimpar}
              onClick$={() => {
                startDate.value = "";
                endDate.value = "";
                onApply$("", "");
                onClose$();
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