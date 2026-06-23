import { component$, useSignal, type PropFunction } from "@builder.io/qwik";
import { decodeEtapas, decodeFilas } from "../task-modal/task-modal";
import type { TaskRow } from "../../utils/tarefasConfig";
import { FILA_COLORS, STATUS_FLOW, formatDate } from "../../utils/tarefasConfig";
import styles from "../../routes/(protected)/tarefas/tarefas.module.css";

export interface TaskCardProps {
  task: TaskRow;
  isDragging?: boolean;
  draggable?: boolean;
  initialMinimized?: boolean; // 👈 nova prop
  onDragStart$?: PropFunction<() => void>;
  onDragEnd$?: PropFunction<() => void>;
  onEdit$: PropFunction<() => void>;
  onAdvance$: PropFunction<() => void>;
  onCancel$: PropFunction<() => void>;
  onToggleEtapa$: PropFunction<(idx: number) => void>;
}

export const TaskCard = component$<TaskCardProps>(({
  task,
  isDragging,
  draggable,
  initialMinimized = false, // 👈 default false (expandido)
  onDragStart$,
  onDragEnd$,
  onEdit$,
  onAdvance$,
  onCancel$,
  onToggleEtapa$,
}) => {
  const expanded = useSignal(false);
  const minimized = useSignal(initialMinimized); // 👈 inicializa com a prop

  const filas = decodeFilas(task.department);
  const etapas = decodeEtapas(task.step);
  const isDone = task.status === "concluido";
  const isCancelled = task.status === "cancelado";
  const isLast = task.status === STATUS_FLOW[STATUS_FLOW.length - 1];
  const dateStr = formatDate(task.completeAt || "Sem data");
  const dateCr = formatDate(task.createdAt || "Sem data");

  return (
    <div
      class={[
        styles.card,
        isDone ? styles.cardDone : "",
        isCancelled ? styles.cardCancelled : "",
        isDragging ? styles.cardDragging : "",
      ]}
      draggable={!isCancelled && (draggable ?? false)}
      onDragStart$={!isCancelled ? onDragStart$ : undefined}
      onDragEnd$={!isCancelled ? onDragEnd$ : undefined}
    >
      <div class={[styles.cardHeader, isCancelled ? styles.cardHeaderCancelled : ""]}>
        <div class={styles.cardHeaderLeft}>
          <span class={styles.cardTitle}>{task.name || "Sem nome"}</span>
          {!isCancelled && (
            <button class={styles.cardEditBtn} onClick$={onEdit$} aria-label="Editar">
              <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="white" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                <path d="M11 4H4a2 2 0 0 0-2 2v14a2 2 0 0 0 2 2h14a2 2 0 0 0 2-2v-7" />
                <path d="M18.5 2.5a2.121 2.121 0 0 1 3 3L12 15l-4 1 1-4 9.5-9.5z" />
              </svg>
            </button>
          )}
        </div>

        <div class={styles.cardHeaderRight}>
          {isCancelled && <span class={styles.cancelledBadge}>Cancelada</span>}
          {isDone && !isCancelled && <span class={styles.doneBadge}>Concluída</span>}
          {!isLast && !isCancelled && !isDone && (
            <button class={styles.advanceBtn} onClick$={onAdvance$} aria-label="Avançar">
              <svg width="12" height="13" viewBox="0 0 24 24" fill="white" stroke="none">
                <polygon points="5 3 19 12 5 21 5 3" />
              </svg>
            </button>
          )}
          <button
            class={styles.minimizeBtn}
            onClick$={() => (minimized.value = !minimized.value)}
            aria-label={minimized.value ? "Expandir card" : "Minimizar card"}
          >
            {minimized.value ? (
              <svg width="12" height="12" viewBox="0 0 24 24" fill="none" stroke="white" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                <polyline points="6 9 12 15 18 9" />
              </svg>
            ) : (
              <svg width="12" height="12" viewBox="0 0 24 24" fill="none" stroke="white" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                <polyline points="18 15 12 9 6 15" />
              </svg>
            )}
          </button>
        </div>
      </div>

      {!minimized.value && (
        <>
          <div class={styles.cardBody}>
            {filas.length > 0 && (
              <div class={styles.cardSection}>
                <div class={styles.cardSectionLabel}>Filas</div>
                <div class={styles.filasGrid}>
                  {filas.map((fila) => (
                    <span
                      key={fila}
                      class={styles.filaBadge}
                      style={{ background: isCancelled ? "#9e9e9e" : (FILA_COLORS[fila] || "#718096") }}
                    >
                      {fila}
                    </span>
                  ))}
                </div>
              </div>
            )}

            {etapas.length > 0 && (
              <div class={styles.cardSection}>
                <div class={styles.cardSectionLabel}>Etapas</div>
                <div class={styles.etapasList}>
                  {etapas.map((etapa, idx) => (
                    <label key={idx} class={styles.etapaRow}>
                      <input
                        type="checkbox"
                        checked={etapa.done}
                        disabled={isCancelled}
                        onChange$={() => !isCancelled && onToggleEtapa$(idx)}
                      />
                      <span class={etapa.done ? styles.etapaDone : ""}>{etapa.name}</span>
                    </label>
                  ))}
                </div>
              </div>
            )}

            {expanded.value && (
              <div class={[styles.expandedDetails, styles.expandedAnimate]}>
                {task.responsible && (
                  <div><strong>Responsável:</strong> {task.responsible}</div>
                )}
                {task.business && (
                  <div><strong>Empresa:</strong> {task.business}</div>
                )}
                {task.createdAt && (
                  <div><strong>Criado em:</strong> {dateCr}</div>
                )}

                {isCancelled ? (
                  <div class={styles.cancelledActions}>
                    <button class={styles.restoreBtn} onClick$={onAdvance$}>
                      <svg width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                        <polyline points="1 4 1 10 7 10" />
                        <path d="M3.51 15a9 9 0 1 0 .49-3.54" />
                      </svg>
                      Restaurar para pendente
                    </button>
                    <button class={styles.deleteBtn} onClick$={onCancel$}>
                      <svg width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                        <polyline points="3 6 5 6 21 6" />
                        <path d="M19 6l-1 14a2 2 0 0 1-2 2H8a2 2 0 0 1-2-2L5 6" />
                        <path d="M10 11v6M14 11v6" />
                        <path d="M9 6V4a1 1 0 0 1 1-1h4a1 1 0 0 1 1 1v2" />
                      </svg>
                      Excluir permanentemente
                    </button>
                  </div>
                ) : (
                  <button class={styles.linkBtn} onClick$={onCancel$}>
                    Cancelar tarefa
                  </button>
                )}
              </div>
            )}

            <button class={styles.expandBtn} onClick$={() => (expanded.value = !expanded.value)}>
              {expanded.value ? "Ver menos ▲" : "Ver mais ▾"}
            </button>
          </div>

          <div class={styles.cardFooter}>
            <div class={styles.footerLeft}>
              <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                <path d="M20 21v-2a4 4 0 0 0-4-4H8a4 4 0 0 0-4 4v2" />
                <circle cx="12" cy="7" r="4" />
              </svg>
              <span>{task.responsible || task.business || "—"}</span>
            </div>
            <div class={styles.footerRight}>{dateStr}</div>
          </div>
        </>
      )}
    </div>
  );
});