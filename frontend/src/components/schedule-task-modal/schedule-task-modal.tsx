import { component$, useSignal, useTask$, type PropFunction, $ } from "@builder.io/qwik";
import styles from "./schedule-task-modal.module.css";

export interface ScheduleTaskModalProps {
  isOpen: boolean;
  taskName?: string;
  onClose$: PropFunction<() => void>;
  onConfirm$: PropFunction<(date: string, description: string) => void>;
}

export default component$<ScheduleTaskModalProps>(({ isOpen, taskName, onClose$, onConfirm$ }) => {
  const date = useSignal("");
  const description = useSignal("");
  const errorMsg = useSignal("");

  useTask$(({ track }) => {
    track(() => isOpen);
    if (isOpen) {
      date.value = "";
      description.value = "";
      errorMsg.value = "";
    }
  });

  const handleConfirm = $(() => {
    if (!date.value) {
      errorMsg.value = "Informe a data para agendar.";
      return;
    }
    errorMsg.value = "";
    onConfirm$(date.value, description.value);
  });

  if (!isOpen) return null;

  return (
    <div class={styles.overlay}>
      <div class={styles.modal}>
        {/* Header */}
        <div class={styles.header}>
          <div class={styles.headerLeft}>
            <div class={styles.iconWrapper}>
              <svg viewBox="0 0 24 24" fill="none" width="28" height="28" stroke="white" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                <rect x="3" y="4" width="18" height="18" rx="2" ry="2" />
                <line x1="16" y1="2" x2="16" y2="6" />
                <line x1="8" y1="2" x2="8" y2="6" />
                <line x1="3" y1="10" x2="21" y2="10" />
              </svg>
            </div>
            <h2 class={styles.title}>Agendar Tarefa</h2>
          </div>
          <div class={styles.headerRight}>
            <button class={styles.btnSalvar} onClick$={handleConfirm}>
              <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" class={styles.saveIcon}>
                <polyline points="20 6 9 17 4 12" />
              </svg>
              <span class={styles.separator}>|</span>
              <span>Confirmar</span>
            </button>
            <button class={styles.btnClose} onClick$={onClose$} aria-label="Fechar">
              <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                <line x1="18" y1="6" x2="6" y2="18" />
                <line x1="6" y1="6" x2="18" y2="18" />
              </svg>
            </button>
          </div>
        </div>

        {/* Body */}
        <div class={styles.formSection}>
          <h3 class={styles.sectionTitle}>
            {taskName ? `"${taskName}"` : "Tarefa"}
          </h3>
          <p class={styles.sectionSubtitle}>Defina a data de agendamento para esta tarefa.</p>

          {errorMsg.value && (
            <div class={styles.errorMsg}>{errorMsg.value}</div>
          )}

          <div class={styles.fieldGroup}>
            <label class={styles.fieldLabel}>Data *</label>
            <input
              type="date"
              class={styles.inputField}
              bind:value={date}
            />
          </div>

          <div class={styles.fieldGroup}>
            <label class={styles.fieldLabel}>Observação <span class={styles.optional}>(opcional)</span></label>
            <input
              type="text"
              class={styles.inputField}
              placeholder="Ex: Treinamento inicial, Reunião de kickoff..."
              bind:value={description}
            />
          </div>
        </div>
      </div>
    </div>
  );
});