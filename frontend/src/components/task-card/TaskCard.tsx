import { component$, useSignal, type PropFunction } from "@builder.io/qwik";
import {
  decodeEtapas,
  decodeFilas,
  type TaskStatus,
} from "../task-modal/task-modal";
import type { TaskRow } from "../../utils/tarefasConfig";
import { FILA_COLORS, STATUS_FLOW, formatDate } from "../../utils/tarefasConfig";
import styles from "../../routes/(protected)/tarefas/tarefas.module.css";

export interface TaskCardProps {
  task: TaskRow;
  isDragging?: boolean;
  draggable?: boolean;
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
  onDragStart$,
  onDragEnd$,
  onEdit$,
  onAdvance$,
  onCancel$,
  onToggleEtapa$,
}) => {
  const expanded = useSignal(false);

  const filas   = decodeFilas(task.department);
  const etapas  = decodeEtapas(task.step);
  const isDone  = task.status === "concluido";
  const isLast  = task.status === STATUS_FLOW[STATUS_FLOW.length - 1];
  const dateStr = formatDate(task.completeAt || task.createdAt);

  return (
    <div
      class={[
        styles.card,
        isDone      ? styles.cardDone      : "",
        isDragging  ? styles.cardDragging  : "",
      ]}
      draggable={draggable ?? false}
      onDragStart$={onDragStart$}
      onDragEnd$={onDragEnd$}
    >
      {/* ── Cabeçalho ─────────────────────────────────────────────────────── */}
      <div class={styles.cardHeader}>
        <div class={styles.cardHeaderLeft}>
          <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="white" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
            <path d="M9 11l3 3L22 4" />
            <path d="M21 12v7a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h11" />
          </svg>
          <span class={styles.cardTitle}>{task.name || "Sem nome"}</span>
          <button class={styles.cardEditBtn} onClick$={onEdit$} aria-label="Editar">
            <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="white" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
              <path d="M11 4H4a2 2 0 0 0-2 2v14a2 2 0 0 0 2 2h14a2 2 0 0 0 2-2v-7" />
              <path d="M18.5 2.5a2.121 2.121 0 0 1 3 3L12 15l-4 1 1-4 9.5-9.5z" />
            </svg>
          </button>
        </div>

        <div class={styles.cardHeaderRight}>
          {isDone && <span class={styles.doneBadge}>Concluída</span>}
          {!isLast && (
            <button class={styles.advanceBtn} onClick$={onAdvance$} aria-label="Avançar">
              <svg width="18" height="18" viewBox="0 0 24 24" fill="white" stroke="none">
                <polygon points="5 3 19 12 5 21 5 3" />
              </svg>
            </button>
          )}
        </div>
      </div>

      {/* ── Corpo ─────────────────────────────────────────────────────────── */}
      <div class={styles.cardBody}>
        {filas.length > 0 && (
          <div class={styles.cardSection}>
            <div class={styles.cardSectionLabel}>Filas</div>
            <div class={styles.filasGrid}>
              {filas.map((fila) => (
                <span
                  key={fila}
                  class={styles.filaBadge}
                  style={{ background: FILA_COLORS[fila] || "#718096" }}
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
                    onChange$={() => onToggleEtapa$(idx)}
                  />
                  <span class={etapa.done ? styles.etapaDone : ""}>{etapa.name}</span>
                </label>
              ))}
            </div>
          </div>
        )}

        {expanded.value && (
          <div class={styles.expandedDetails}>
            {task.responsible && (
              <div><strong>Responsável:</strong> {task.responsible}</div>
            )}
            {task.business && (
              <div><strong>Empresa:</strong> {task.business}</div>
            )}
            <button class={styles.linkBtn} onClick$={onCancel$}>
              Remover tarefa
            </button>
          </div>
        )}

        <button
          class={styles.expandBtn}
          onClick$={() => (expanded.value = !expanded.value)}
        >
          {expanded.value ? "Ver menos ▲" : "Ver mais ▾"}
        </button>
      </div>

      {/* ── Rodapé ────────────────────────────────────────────────────────── */}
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
    </div>
  );
});