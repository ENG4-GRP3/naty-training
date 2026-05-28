import { component$, useSignal, useVisibleTask$, $ } from "@builder.io/qwik";
import type { DocumentHead } from "@builder.io/qwik-city";
import { Navbar } from "../../../components/navbar/navbar";
import TaskModal, {
  decodeEtapas,
  encodeEtapas,
  type TaskPayload,
  type TaskStatus,
} from "../../../components/task-modal/task-modal";
import { TaskCard } from "../../../components/task-card/TaskCard";
import { COLUMNS, STATUS_FLOW } from "../../../utils/tarefasConfig";
import type { TaskRow } from "../../../utils/tarefasConfig";
import styles from "./tarefas.module.css";

const API_URL = "http://localhost:8080";

export default component$(() => {
  const isNavbarCollapsed = useSignal(false);
  const isModalOpen       = useSignal(false);
  const editingTask       = useSignal<TaskPayload | null>(null);
  const showCancelled     = useSignal(false);

  const tasks     = useSignal<TaskRow[]>([]);
  const isLoading = useSignal(true);
  const errorMsg  = useSignal("");
  const search    = useSignal("");

  const draggedTaskId  = useSignal<string>("");
  const dragOverColumn = useSignal<string>("");

  // ─── Fetch ──────────────────────────────────────────────────────────────────
  const fetchTasks = $(async () => {
    isLoading.value = true;
    errorMsg.value  = "";
    try {
      const token = localStorage.getItem("accessToken") ?? sessionStorage.getItem("accessToken");
      const res = await fetch(`${API_URL}/task`, {
        headers: {
          "Content-Type": "application/json",
          ...(token ? { Authorization: `Bearer ${token}` } : {}),
        },
      });
      if (!res.ok) throw new Error(`Erro ${res.status}`);
      tasks.value = await res.json();
    } catch (e: any) {
      errorMsg.value = "Erro ao carregar tarefas: " + e.message;
    } finally {
      isLoading.value = false;
    }
  });

  useVisibleTask$(async () => { await fetchTasks(); });

  // ─── Persist ────────────────────────────────────────────────────────────────
  const persistTask = $(async (task: TaskRow) => {
    const token = localStorage.getItem("accessToken") ?? sessionStorage.getItem("accessToken");
    const res = await fetch(`${API_URL}/task/${task.id}`, {
      method: "PUT",
      headers: {
        "Content-Type": "application/json",
        ...(token ? { Authorization: `Bearer ${token}` } : {}),
      },
      body: JSON.stringify({
        name:        task.name,
        responsible: task.responsible,
        businessId:  task.businessId,
        step:        task.step,
        department:  task.department,
        status:      task.status,
      }),
    });
    if (!res.ok) throw new Error(`Erro ao atualizar: ${res.status}`);
  });

  // ─── Handlers ───────────────────────────────────────────────────────────────
  const advanceStatus = $(async (task: TaskRow) => {
    const idx = STATUS_FLOW.indexOf(task.status as TaskStatus);
    if (idx === -1 || idx >= STATUS_FLOW.length - 1) return;
    const updated = { ...task, status: STATUS_FLOW[idx + 1] };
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
    const allDone  = etapas.length > 0 && etapas.every((e) => e.done);
    const newStatus: TaskStatus = allDone
      ? "concluido"
      : (task.status as TaskStatus) === "concluido"
        ? "em treinamento"
        : (task.status as TaskStatus);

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
    if (!confirm("Tem certeza que deseja remover esta tarefa?")) return;
    const token = localStorage.getItem("accessToken") ?? sessionStorage.getItem("accessToken");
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
      id:          task.id,
      name:        task.name,
      responsible: task.responsible  || "",
      businessId:  task.businessId   || "",
      business:    task.business     || "",
      step:        task.step         || "",
      department:  task.department   || "",
      status:      (task.status as TaskStatus) || "pendente",
    };
    isModalOpen.value = true;
  });

  // ─── Derivados ──────────────────────────────────────────────────────────────
  const filtered = () => {
    const q = search.value.toLowerCase();
    return tasks.value.filter((t) =>
      !q ||
      t.name?.toLowerCase().includes(q)        ||
      t.business?.toLowerCase().includes(q)    ||
      t.responsible?.toLowerCase().includes(q)
    );
  };

  const tasksByColumn   = (status: TaskStatus) => filtered().filter((t) => t.status === status);
  const cancelledTasks  = ()                    => filtered().filter((t) => t.status === "cancelado");

  // ─── Render ─────────────────────────────────────────────────────────────────
  return (
    <div class={[styles.layoutWrapper, isNavbarCollapsed.value ? styles.collapsedLayout : ""]}>
      <Navbar
        isCollapsed={isNavbarCollapsed.value}
        onToggle$={() => (isNavbarCollapsed.value = !isNavbarCollapsed.value)}
      />

      <div class={styles.tarefasContainer}>
        {/* ── Header ──────────────────────────────────────────────────────── */}
        <header class={styles.header}>
          <h1 class={styles.headerTitle}>Tarefas</h1>
        </header>

        <main class={styles.content}>
          {/* ── Toolbar ─────────────────────────────────────────────────── */}
          <div class={styles.toolbar}>
            <div class={styles.searchWrapper}>
              <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                <polygon points="22 3 2 3 10 12.46 10 19 14 21 14 12.46 22 3" />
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
                <path d="M11 4H4a2 2 0 0 0-2 2v14a2 2 0 0 0 2 2h14a2 2 0 0 0 2-2v-7" />
                <path d="M18.5 2.5a2.121 2.121 0 0 1 3 3L12 15l-4 1 1-4 9.5-9.5z" />
              </svg>
              <span class={styles.toolbarSep}>|</span>
              <span>Adicionar</span>
            </button>

            <button class={styles.toolbarIconBtn} aria-label="Configurações">
              <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                <circle cx="12" cy="12" r="3" />
                <path d="M19.4 15a1.65 1.65 0 0 0 .33 1.82l.06.06a2 2 0 1 1-2.83 2.83l-.06-.06a1.65 1.65 0 0 0-1.82-.33 1.65 1.65 0 0 0-1 1.51V21a2 2 0 0 1-4 0v-.09a1.65 1.65 0 0 0-1-1.51 1.65 1.65 0 0 0-1.82.33l-.06.06a2 2 0 1 1-2.83-2.83l.06-.06a1.65 1.65 0 0 0 .33-1.82 1.65 1.65 0 0 0-1.51-1H3a2 2 0 0 1 0-4h.09a1.65 1.65 0 0 0 1.51-1 1.65 1.65 0 0 0-.33-1.82l-.06-.06a2 2 0 1 1 2.83-2.83l.06.06a1.65 1.65 0 0 0 1.82.33H9a1.65 1.65 0 0 0 1-1.51V3a2 2 0 0 1 4 0v.09a1.65 1.65 0 0 0 1 1.51 1.65 1.65 0 0 0 1.82-.33l.06-.06a2 2 0 1 1 2.83 2.83l-.06.06a1.65 1.65 0 0 0-.33 1.82V9a1.65 1.65 0 0 0 1.51 1H21a2 2 0 0 1 0 4h-.09a1.65 1.65 0 0 0-1.51 1z" />
              </svg>
            </button>

            <button
              class={[styles.toolbarBtn, showCancelled.value ? styles.toolbarBtnActive : ""]}
              onClick$={() => (showCancelled.value = !showCancelled.value)}
            >
              <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="#e74c3c" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                <circle cx="12" cy="12" r="10" />
                <line x1="15" y1="9"  x2="9"  y2="15" />
                <line x1="9"  y1="9"  x2="15" y2="15" />
              </svg>
              <span class={styles.toolbarSep}>|</span>
              <span>Canceladas</span>
            </button>
          </div>

          {errorMsg.value && (
            <p class={styles.errorMsg}>{errorMsg.value}</p>
          )}

          {/* ── Kanban ──────────────────────────────────────────────────── */}
          {!showCancelled.value ? (
            <div class={styles.kanbanBoard}>
              {COLUMNS.map((col) => (
                <div
                  key={col.key}
                  class={[
                    styles.kanbanColumn,
                    dragOverColumn.value === col.key ? styles.columnDragOver : "",
                  ]}
                  preventdefault:dragover
                  onDragOver$={() => { if (draggedTaskId.value) dragOverColumn.value = col.key; }}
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
                    draggedTaskId.value  = "";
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
                            draggedTaskId.value  = "";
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
            /* ── Canceladas ─────────────────────────────────────────────── */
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

      {/* ── Modal ─────────────────────────────────────────────────────────── */}
      <TaskModal
        isOpen={isModalOpen.value}
        onClose$={() => (isModalOpen.value = false)}
        onSaved$={async () => { await fetchTasks(); }}
        initialTask={editingTask.value}
      />
    </div>
  );
});

export const head: DocumentHead = {
  title: "NatyTraining - Tarefas",
};