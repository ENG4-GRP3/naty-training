import { component$, useSignal, useVisibleTask$, $, type PropFunction } from "@builder.io/qwik";
import type { DocumentHead } from "@builder.io/qwik-city";
import { Navbar } from "../../../components/navbar/navbar";
import TaskModal, {
  decodeEtapas,
  decodeFilas,
  encodeEtapas,
  type TaskPayload,
  type TaskStatus,
} from "../../../components/task-modal/task-modal";
import styles from "./tarefas.module.css";

const API_URL = "http://localhost:8080";

const FILA_COLORS: Record<string, string> = {
  Analista: "#26c281",
  Suporte: "#c9bd2f",
  Administrador: "#c0392b",
  Master: "#3b5cdc",
  Comercial: "#3498db",
};

const STATUS_FLOW: TaskStatus[] = ["pendente", "agendado", "em treinamento", "concluido"];

interface Column {
  key: TaskStatus;
  label: string;
}

const COLUMNS: Column[] = [
  { key: "pendente", label: "Pendente" },
  { key: "agendado", label: "Ag. Treinamento" },
  { key: "em treinamento", label: "Em Treinamento" },
  { key: "concluido", label: "Treinado" },
];

interface TaskRow {
  id: string;
  name: string;
  responsible: string;
  businessId: string;
  business: string;
  step: string;
  department: string;
  status: TaskStatus | string;
  createdAt: string;
  completeAt: string | null;
}

const formatDate = (raw: string | null) => {
  if (!raw) return "";
  const d = new Date(raw);
  if (isNaN(d.getTime())) return raw;
  return d.toLocaleDateString("pt-BR");
};

export default component$(() => {
  const isNavbarCollapsed = useSignal(false);
  const isModalOpen = useSignal(false);
  const editingTask = useSignal<TaskPayload | null>(null);
  const showCancelled = useSignal(false);

  const tasks = useSignal<TaskRow[]>([]);
  const isLoading = useSignal(true);
  const errorMsg = useSignal("");
  const search = useSignal("");

  const draggedTaskId = useSignal<string>("");
  const dragOverColumn = useSignal<string>("");

  const fetchTasks = $(async () => {
    isLoading.value = true;
    errorMsg.value = "";
    try {
      const token = localStorage.getItem("accessToken") ?? sessionStorage.getItem("accessToken");
      const res = await fetch(`${API_URL}/task`, {
        headers: {
          "Content-Type": "application/json",
          ...(token ? { Authorization: `Bearer ${token}` } : {}),
        },
      });
      if (!res.ok) throw new Error(`Erro ${res.status}`);
      const data: TaskRow[] = await res.json();
      tasks.value = data;
    } catch (e: any) {
      errorMsg.value = "Erro ao carregar tarefas: " + e.message;
    } finally {
      isLoading.value = false;
    }
  });

  useVisibleTask$(async () => {
    await fetchTasks();
  });

  const persistTask = $(async (task: TaskRow) => {
    const token = localStorage.getItem("accessToken") ?? sessionStorage.getItem("accessToken");
    const payload = {
      name: task.name,
      responsible: task.responsible,
      businessId: task.businessId,
      step: task.step,
      department: task.department,
      status: task.status,
    };
    const res = await fetch(`${API_URL}/task/${task.id}`, {
      method: "PUT",
      headers: {
        "Content-Type": "application/json",
        ...(token ? { Authorization: `Bearer ${token}` } : {}),
      },
      body: JSON.stringify(payload),
    });
    if (!res.ok) throw new Error(`Erro ao atualizar: ${res.status}`);
  });

  const advanceStatus = $(async (task: TaskRow) => {
    const idx = STATUS_FLOW.indexOf(task.status as TaskStatus);
    if (idx === -1 || idx >= STATUS_FLOW.length - 1) return;
    const next = STATUS_FLOW[idx + 1];
    const updated = { ...task, status: next };
    tasks.value = tasks.value.map((t) => (t.id === task.id ? updated : t));
    try {
      await persistTask(updated);
    } catch (e: any) {
      errorMsg.value = e.message;
      await fetchTasks();
    }
  });

  const moveTask = $(async (taskId: string, newStatus: TaskStatus) => {
    const task = tasks.value.find((t) => t.id === taskId);
    if (!task || task.status === newStatus) return;
    const updated = { ...task, status: newStatus };
    tasks.value = tasks.value.map((t) => (t.id === taskId ? updated : t));
    try {
      await persistTask(updated);
    } catch (e: any) {
      errorMsg.value = e.message;
      await fetchTasks();
    }
  });

  const toggleEtapa = $(async (taskId: string, etapaIdx: number) => {
    const task = tasks.value.find((t) => t.id === taskId);
    if (!task) return;
    const etapas = decodeEtapas(task.step);
    if (etapaIdx >= etapas.length) return;
    etapas[etapaIdx] = { ...etapas[etapaIdx], done: !etapas[etapaIdx].done };

    const allDone = etapas.length > 0 && etapas.every((e) => e.done);
    const newStatus: TaskStatus =
      allDone ? "concluido" : (task.status as TaskStatus) === "concluido" ? "em treinamento" : (task.status as TaskStatus);

    const updated = { ...task, step: encodeEtapas(etapas), status: newStatus };
    tasks.value = tasks.value.map((t) => (t.id === taskId ? updated : t));
    try {
      await persistTask(updated);
    } catch (e: any) {
      errorMsg.value = e.message;
      await fetchTasks();
    }
  });

  const cancelTask = $(async (taskId: string) => {
    const token = localStorage.getItem("accessToken") ?? sessionStorage.getItem("accessToken");
    if (!confirm("Tem certeza que deseja remover esta tarefa?")) return;
    try {
      const res = await fetch(`${API_URL}/task/${taskId}`, {
        method: "DELETE",
        headers: token ? { Authorization: `Bearer ${token}` } : {},
      });
      if (!res.ok) throw new Error(`Erro ${res.status}`);
      tasks.value = tasks.value.filter((t) => t.id !== taskId);
    } catch (e: any) {
      errorMsg.value = "Erro ao remover: " + e.message;
    }
  });

  const openCreateModal = $(() => {
    editingTask.value = null;
    isModalOpen.value = true;
  });

  const openEditModal = $((task: TaskRow) => {
    editingTask.value = {
      id: task.id,
      name: task.name,
      responsible: task.responsible || "",
      businessId: task.businessId || "",
      business: task.business || "",
      step: task.step || "",
      department: task.department || "",
      status: (task.status as TaskStatus) || "pendente",
    };
    isModalOpen.value = true;
  });

  const filtered = () => {
    return tasks.value.filter((t) => {
      const matchSearch =
        !search.value ||
        t.name?.toLowerCase().includes(search.value.toLowerCase()) ||
        t.business?.toLowerCase().includes(search.value.toLowerCase()) ||
        t.responsible?.toLowerCase().includes(search.value.toLowerCase());
      return matchSearch;
    });
  };

  const tasksByColumn = (status: TaskStatus) =>
    filtered().filter((t) => t.status === status);

  const cancelledTasks = () => filtered().filter((t) => t.status === "cancelado");

  return (
    <div class={[styles.layoutWrapper, isNavbarCollapsed.value ? styles.collapsedLayout : ""]}>
      <Navbar
        isCollapsed={isNavbarCollapsed.value}
        onToggle$={() => (isNavbarCollapsed.value = !isNavbarCollapsed.value)}
      />
      <div class={styles.tarefasContainer}>
        <header class={styles.header}>
          <h1 class={styles.headerTitle}>Tarefas</h1>
        </header>

        <main class={styles.content}>
          {/* Toolbar */}
          <div class={styles.toolbar}>
            <div class={styles.searchWrapper}>
              <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                <polygon points="22 3 2 3 10 12.46 10 19 14 21 14 12.46 22 3"></polygon>
              </svg>
              <span class={styles.toolbarSep}>|</span>
              <input
                type="text"
                class={styles.searchInput}
                placeholder="Filtrar"
                value={search.value}
                onInput$={(e) => (search.value = (e.target as HTMLInputElement).value)}
              />
            </div>

            <button class={styles.toolbarBtn} onClick$={openCreateModal}>
              <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                <path d="M11 4H4a2 2 0 0 0-2 2v14a2 2 0 0 0 2 2h14a2 2 0 0 0 2-2v-7"></path>
                <path d="M18.5 2.5a2.121 2.121 0 0 1 3 3L12 15l-4 1 1-4 9.5-9.5z"></path>
              </svg>
              <span class={styles.toolbarSep}>|</span>
              <span>Adicionar</span>
            </button>

            <button class={styles.toolbarIconBtn} aria-label="Configurações">
              <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                <circle cx="12" cy="12" r="3"></circle>
                <path d="M19.4 15a1.65 1.65 0 0 0 .33 1.82l.06.06a2 2 0 1 1-2.83 2.83l-.06-.06a1.65 1.65 0 0 0-1.82-.33 1.65 1.65 0 0 0-1 1.51V21a2 2 0 0 1-4 0v-.09a1.65 1.65 0 0 0-1-1.51 1.65 1.65 0 0 0-1.82.33l-.06.06a2 2 0 1 1-2.83-2.83l.06-.06a1.65 1.65 0 0 0 .33-1.82 1.65 1.65 0 0 0-1.51-1H3a2 2 0 0 1 0-4h.09a1.65 1.65 0 0 0 1.51-1 1.65 1.65 0 0 0-.33-1.82l-.06-.06a2 2 0 1 1 2.83-2.83l.06.06a1.65 1.65 0 0 0 1.82.33H9a1.65 1.65 0 0 0 1-1.51V3a2 2 0 0 1 4 0v.09a1.65 1.65 0 0 0 1 1.51 1.65 1.65 0 0 0 1.82-.33l.06-.06a2 2 0 1 1 2.83 2.83l-.06.06a1.65 1.65 0 0 0-.33 1.82V9a1.65 1.65 0 0 0 1.51 1H21a2 2 0 0 1 0 4h-.09a1.65 1.65 0 0 0-1.51 1z"></path>
              </svg>
            </button>

            <button
              class={[styles.toolbarBtn, showCancelled.value ? styles.toolbarBtnActive : ""]}
              onClick$={() => (showCancelled.value = !showCancelled.value)}
            >
              <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="#e74c3c" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                <circle cx="12" cy="12" r="10"></circle>
                <line x1="15" y1="9" x2="9" y2="15"></line>
                <line x1="9" y1="9" x2="15" y2="15"></line>
              </svg>
              <span class={styles.toolbarSep}>|</span>
              <span>Canceladas</span>
            </button>
          </div>

          {errorMsg.value && (
            <p class={styles.errorMsg}>{errorMsg.value}</p>
          )}

          {/* Kanban board */}
          {!showCancelled.value ? (
            <div class={styles.kanbanBoard}>
              {COLUMNS.map((col) => (
                <div
                  class={[
                    styles.kanbanColumn,
                    dragOverColumn.value === col.key ? styles.columnDragOver : "",
                  ]}
                  key={col.key}
                  preventdefault:dragover
                  onDragOver$={() => {
                    if (draggedTaskId.value) dragOverColumn.value = col.key;
                  }}
                  onDragLeave$={(e) => {
                    const related = e.relatedTarget as Node | null;
                    if (!related || !(e.currentTarget as HTMLElement).contains(related)) {
                      if (dragOverColumn.value === col.key) dragOverColumn.value = "";
                    }
                  }}
                  preventdefault:drop
                  onDrop$={() => {
                    const id = draggedTaskId.value;
                    dragOverColumn.value = "";
                    draggedTaskId.value = "";
                    if (id) moveTask(id, col.key);
                  }}
                >
                  <div class={styles.columnHeader}>
                    <span class={styles.columnTitle}>{col.label}</span>
                  </div>
                  <div class={styles.columnBody}>
                    {isLoading.value ? (
                      <div class={styles.placeholder}>Carregando...</div>
                    ) : tasksByColumn(col.key).length === 0 ? (
                      <div class={styles.placeholder}>—</div>
                    ) : (
                      tasksByColumn(col.key).map((task) => (
                        <TaskCard
                          key={task.id}
                          task={task}
                          draggable={true}
                          isDragging={draggedTaskId.value === task.id}
                          onDragStart$={() => (draggedTaskId.value = task.id)}
                          onDragEnd$={() => {
                            draggedTaskId.value = "";
                            dragOverColumn.value = "";
                          }}
                          onEdit$={() => openEditModal(task)}
                          onAdvance$={() => advanceStatus(task)}
                          onCancel$={() => cancelTask(task.id)}
                          onToggleEtapa$={(idx: number) => toggleEtapa(task.id, idx)}
                        />
                      ))
                    )}
                  </div>
                </div>
              ))}
            </div>
          ) : (
            <div class={styles.cancelledView}>
              <h2 class={styles.cancelledTitle}>Tarefas canceladas</h2>
              {cancelledTasks().length === 0 ? (
                <p class={styles.placeholder}>
                  Nenhuma tarefa cancelada. (Tarefas excluídas não ficam armazenadas.)
                </p>
              ) : (
                <div class={styles.cancelledList}>
                  {cancelledTasks().map((task) => (
                    <TaskCard
                      key={task.id}
                      task={task}
                      onEdit$={() => openEditModal(task)}
                      onAdvance$={() => advanceStatus(task)}
                      onCancel$={() => cancelTask(task.id)}
                      onToggleEtapa$={(idx: number) => toggleEtapa(task.id, idx)}
                    />
                  ))}
                </div>
              )}
            </div>
          )}
        </main>
      </div>

      <TaskModal
        isOpen={isModalOpen.value}
        onClose$={() => (isModalOpen.value = false)}
        onSaved$={async () => {
          await fetchTasks();
        }}
        initialTask={editingTask.value}
      />
    </div>
  );
});

interface TaskCardProps {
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

const TaskCard = component$<TaskCardProps>(({ task, isDragging, draggable, onDragStart$, onDragEnd$, onEdit$, onAdvance$, onCancel$, onToggleEtapa$ }) => {
  const expanded = useSignal(false);
  const filas = decodeFilas(task.department);
  const etapas = decodeEtapas(task.step);
  const isDone = task.status === "concluido";
  const isLast = task.status === STATUS_FLOW[STATUS_FLOW.length - 1];
  const dateStr = formatDate(task.completeAt || task.createdAt);

  return (
    <div
      class={[styles.card, isDone ? styles.cardDone : "", isDragging ? styles.cardDragging : ""]}
      draggable={draggable ?? false}
      onDragStart$={onDragStart$}
      onDragEnd$={onDragEnd$}
    >
      <div class={styles.cardHeader}>
        <div class={styles.cardHeaderLeft}>
          <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="white" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
            <path d="M9 11l3 3L22 4" />
            <path d="M21 12v7a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h11" />
          </svg>
          <span class={styles.cardTitle}>{task.name || "Sem nome"}</span>
          <button class={styles.cardEditBtn} onClick$={onEdit$} aria-label="Editar">
            <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="white" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
              <path d="M11 4H4a2 2 0 0 0-2 2v14a2 2 0 0 0 2 2h14a2 2 0 0 0 2-2v-7"></path>
              <path d="M18.5 2.5a2.121 2.121 0 0 1 3 3L12 15l-4 1 1-4 9.5-9.5z"></path>
            </svg>
          </button>
        </div>
        <div class={styles.cardHeaderRight}>
          {isDone && <span class={styles.doneBadge}>Concluída</span>}
          {!isLast && (
            <button class={styles.advanceBtn} onClick$={onAdvance$} aria-label="Avançar">
              <svg width="18" height="18" viewBox="0 0 24 24" fill="white" stroke="none">
                <polygon points="5 3 19 12 5 21 5 3"></polygon>
              </svg>
            </button>
          )}
        </div>
      </div>

      <div class={styles.cardBody}>
        {filas.length > 0 && (
          <div class={styles.cardSection}>
            <div class={styles.cardSectionLabel}>Filas</div>
            <div class={styles.filasGrid}>
              {filas.map((fila) => (
                <span
                  class={styles.filaBadge}
                  key={fila}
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
                <label class={styles.etapaRow} key={idx}>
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
              <div>
                <strong>Responsável:</strong> {task.responsible}
              </div>
            )}
            {task.business && (
              <div>
                <strong>Empresa:</strong> {task.business}
              </div>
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

      <div class={styles.cardFooter}>
        <div class={styles.footerLeft}>
          <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
            <path d="M20 21v-2a4 4 0 0 0-4-4H8a4 4 0 0 0-4 4v2"></path>
            <circle cx="12" cy="7" r="4"></circle>
          </svg>
          <span>{task.responsible || task.business || "—"}</span>
        </div>
        <div class={styles.footerRight}>{dateStr}</div>
      </div>
    </div>
  );
});

export const head: DocumentHead = {
  title: "NatyTraining - Tarefas",
};
