import { component$, useSignal, useTask$, type PropFunction, $, type QRL } from "@builder.io/qwik";
import styles from "./task-modal.module.css";
import CompanySelectModal from "./company-select-modal";

const API_URL = "http://localhost:8080";

const DEFAULT_FILAS = ["Analista", "Suporte", "Administrador", "Master", "Comercial"];

const FILA_COLORS: Record<string, string> = {
  Analista: "#26c281",
  Suporte: "#c9bd2f",
  Administrador: "#c0392b",
  Master: "#3b5cdc",
  Comercial: "#3498db",
};

export type TaskStatus = "pendente" | "agendado" | "em treinamento" | "concluido" | "cancelado";

export interface TaskPayload {
  id?: string;
  name: string;
  responsible: string;
  businessId: string;
  business: string;
  step: string;
  department: string;
  status: TaskStatus;
}

export interface TaskModalProps {
  isOpen: boolean;
  onClose$: PropFunction<() => void>;
  onSaved$: PropFunction<() => void>;
  initialTask?: TaskPayload | null;
}

interface Etapa {
  name: string;
  done: boolean;
}

interface DataItem {
  date: string;
  description: string;
}

export const encodeEtapas = (etapas: Etapa[]): string =>
  etapas.map((e) => `${e.done ? "1" : "0"}::${e.name.replace(/\|/g, "/")}`).join("|");

export const decodeEtapas = (raw: string | null | undefined): Etapa[] => {
  if (!raw) return [];
  return raw
    .split("|")
    .filter(Boolean)
    .map((piece) => {
      const idx = piece.indexOf("::");
      if (idx === -1) return { name: piece, done: false };
      return { name: piece.slice(idx + 2), done: piece.slice(0, idx) === "1" };
    });
};

export const encodeFilas = (filas: string[]): string => filas.join(",");

export const decodeFilas = (raw: string | null | undefined): string[] => {
  if (!raw) return [];
  return raw
    .split(",")
    .map((s) => s.trim())
    .filter(Boolean);
};

export default component$<TaskModalProps>(({ isOpen, onClose$, onSaved$, initialTask }) => {
  const taskName = useSignal("");
  const responsible = useSignal("");
  const business = useSignal("");
  const businessId = useSignal("");
  const newEtapa = useSignal("");
  const newDataDescription = useSignal("");
  const newDataDate = useSignal("");
  const newFilaName = useSignal("");

  const isCompanyModalOpen = useSignal(false);
  const etapas = useSignal<Etapa[]>([]);
  const datas = useSignal<DataItem[]>([]);
  const availableFilas = useSignal<string[]>([...DEFAULT_FILAS]);
  const selectedFilas = useSignal<string[]>([]);

  const isSaving = useSignal(false);
  const errorMsg = useSignal("");

  // Reset form when modal opens / initialTask changes
  useTask$(({ track }) => {
    track(() => isOpen);
    track(() => initialTask?.id);

    if (!isOpen) return;

    if (initialTask) {
      taskName.value = initialTask.name ?? "";
      responsible.value = initialTask.responsible ?? "";
      business.value = initialTask.business ?? "";
      businessId.value = initialTask.businessId ?? "";
      etapas.value = decodeEtapas(initialTask.step);
      const filas = decodeFilas(initialTask.department);
      selectedFilas.value = filas.length ? filas : [...DEFAULT_FILAS.slice(0, 4)];
      const merged = Array.from(new Set([...DEFAULT_FILAS, ...filas]));
      availableFilas.value = merged;
    } else {
      taskName.value = "";
      responsible.value = "";
      business.value = "";
      businessId.value = "";
      etapas.value = [];
      datas.value = [];
      selectedFilas.value = [...DEFAULT_FILAS.slice(0, 4)];
      availableFilas.value = [...DEFAULT_FILAS];
    }
    errorMsg.value = "";
    newEtapa.value = "";
    newDataDescription.value = "";
    newDataDate.value = "";
    newFilaName.value = "";
  });

  const addEtapa: QRL<() => void> = $(() => {
    const v = newEtapa.value.trim();
    if (!v) return;
    etapas.value = [...etapas.value, { name: v, done: false }];
    newEtapa.value = "";
  });

  const toggleEtapa: QRL<(idx: number) => void> = $((idx: number) => {
    etapas.value = etapas.value.map((e, i) => (i === idx ? { ...e, done: !e.done } : e));
  });

  const removeEtapa: QRL<(idx: number) => void> = $((idx: number) => {
    etapas.value = etapas.value.filter((_, i) => i !== idx);
  });

  const addData: QRL<() => void> = $(() => {
    const desc = newDataDescription.value.trim();
    const date = newDataDate.value.trim();
    if (!desc || !date) return;
    datas.value = [...datas.value, { date, description: desc }];
    newDataDescription.value = "";
    newDataDate.value = "";
  });

  const removeData: QRL<(idx: number) => void> = $((idx: number) => {
    datas.value = datas.value.filter((_, i) => i !== idx);
  });

  const toggleFila: QRL<(name: string) => void> = $((name: string) => {
    selectedFilas.value = selectedFilas.value.includes(name)
      ? selectedFilas.value.filter((f) => f !== name)
      : [...selectedFilas.value, name];
  });

  const removeFila: QRL<(name: string) => void> = $((name: string) => {
    availableFilas.value = availableFilas.value.filter((f) => f !== name);
    selectedFilas.value = selectedFilas.value.filter((f) => f !== name);
  });

  const addFila: QRL<() => void> = $(() => {
    const v = newFilaName.value.trim();
    if (!v) return;
    if (!availableFilas.value.includes(v)) {
      availableFilas.value = [...availableFilas.value, v];
    }
    if (!selectedFilas.value.includes(v)) {
      selectedFilas.value = [...selectedFilas.value, v];
    }
    newFilaName.value = "";
  });

  const handleSave = $(async () => {
    if (!taskName.value.trim()) {
      errorMsg.value = "Informe o nome da tarefa.";
      return;
    }

    if (!businessId.value.trim()) {
      errorMsg.value = "Selecione uma empresa para a tarefa.";
      return;
    }

    //if (datas.value.length === 0) {
    //  errorMsg.value = "Adicione pelo menos uma data.";
    //  return;
    //}

    if (selectedFilas.value.length === 0) {
      errorMsg.value = "Selecione pelo menos uma fila.";
      return;
    }

    isSaving.value = true;
    errorMsg.value = "";

    try {
      const token = localStorage.getItem("accessToken") ?? sessionStorage.getItem("accessToken");

      const allDone = etapas.value.length > 0 && etapas.value.every((e) => e.done);

      const defaultStatus: TaskStatus = datas.value.length > 0 ? "agendado" : "pendente";

      const status: TaskStatus = allDone
        ? "concluido"
        : initialTask?.status && initialTask.status !== "pendente" && initialTask.status !== "agendado"
          ? initialTask.status  // preserva status mais avançado (em treinamento, etc.)
          : defaultStatus;

      const payload = {
        name: taskName.value.trim(),
        responsible: responsible.value.trim(),
        businessId: businessId.value,
        step: encodeEtapas(etapas.value),
        department: encodeFilas(selectedFilas.value),
        status,
      };

      const isEdit = Boolean(initialTask?.id);
      const res = await fetch(`${API_URL}/task${isEdit ? `/${initialTask!.id}` : ""}`, {
        method: isEdit ? "PUT" : "POST",
        headers: {
          "Content-Type": "application/json",
          ...(token ? { Authorization: `Bearer ${token}` } : {}),
        },
        body: JSON.stringify(payload),
      });

      if (!res.ok) throw new Error(`Erro ao salvar: ${res.status}`);

      await onSaved$();
      await onClose$();
    } catch (e: any) {
      errorMsg.value = e.message || "Erro ao salvar.";
    } finally {
      isSaving.value = false;
    }
  });

  if (!isOpen) return null;

  return (
    <div class={styles.overlay}>
      <div class={styles.modal}>
        {/* Header */}
        <div class={styles.header}>
          <div class={styles.headerLeft}>
            <div class={styles.iconWrapper}>
              <svg viewBox="0 0 24 24" fill="none" width="26" height="26" stroke="white" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                <path d="M9 11l3 3L22 4" />
                <path d="M21 12v7a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h11" />
              </svg>
            </div>
            <h2 class={styles.title}>Tarefas</h2>
          </div>
          <div class={styles.headerRight}>
            <button class={styles.btnSalvar} onClick$={handleSave} disabled={isSaving.value}>
              <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="#26c281" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                <path d="M19 21H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h11l5 5v11a2 2 0 0 1-2 2z"></path>
                <polyline points="17 21 17 13 7 13 7 21"></polyline>
                <polyline points="7 3 7 8 15 8"></polyline>
              </svg>
              <span class={styles.separator}>|</span>
              <span>{isSaving.value ? "Salvando..." : "Salvar"}</span>
            </button>
            <button class={styles.btnClose} onClick$={onClose$} aria-label="Fechar">
              <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                <line x1="18" y1="6" x2="6" y2="18"></line>
                <line x1="6" y1="6" x2="18" y2="18"></line>
              </svg>
            </button>
          </div>
        </div>

        {/* Title banner */}
        <div class={styles.titleBanner}>
          <input
            class={styles.titleInput}
            type="text"
            placeholder="Nome da tarefa"
            bind:value={taskName}
            disabled={isSaving.value}
          />
        </div>

        {errorMsg.value && <div class={styles.errorMsg}>{errorMsg.value}</div>}

        {/* Body */}
        <div class={styles.body}>
          {/* Left column */}
          <div class={styles.leftCol}>
            <div class={styles.fieldGroup}>
              <label class={styles.fieldLabel}>Responsável</label>
              <input
                class={styles.textInput}
                type="text"
                placeholder="Nome do responsável"
                bind:value={responsible}
                disabled={isSaving.value}
              />
            </div>

            <div class={styles.fieldGroup}>
              <label class={styles.fieldLabel}>
                Empresa
                {/*
                <span class={styles.editIcon} onClick$={() => { if (!isSaving.value) isCompanyModalOpen.value = true; }}>
                  <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                    <path d="M11 4H4a2 2 0 0 0-2 2v14a2 2 0 0 0 2 2h14a2 2 0 0 0 2-2v-7"></path>
                    <path d="M18.5 2.5a2.121 2.121 0 0 1 3 3L12 15l-4 1 1-4 9.5-9.5z"></path>
                  </svg>
                </span>
                */}
              </label>
              <div
                class={styles.textSelect}
                style={{ display: "flex", alignItems: "center", minHeight: "38px" }}
                onClick$={() => { if (!isSaving.value) isCompanyModalOpen.value = true; }}
              >
                {business.value || <span>Selecione uma empresa...</span>}
              </div>
            </div>

            <div class={styles.fieldGroup}>
              <label class={styles.fieldLabel}>Etapas</label>
              <div class={styles.itemList} style={{ maxHeight: "70px", overflowY: "auto", paddingRight: "8px" }}>
                {etapas.value.length === 0 && (
                  <div class={styles.emptyHint}>Nenhuma etapa adicionada.</div>
                )}
                {etapas.value.map((e, idx) => (
                  <div class={styles.listRow} key={idx}>
                    <label class={styles.checkRow}>
                      <input
                        type="checkbox"
                        checked={e.done}
                        onChange$={() => toggleEtapa(idx)}
                        disabled={isSaving.value}
                      />
                      <span class={e.done ? styles.checkedText : ""}>
                        {idx + 1}. {e.name}
                      </span>
                    </label>
                    <button class={styles.removeBtn} onClick$={() => removeEtapa(idx)} disabled={isSaving.value} aria-label="Remover">
                      <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                        <circle cx="12" cy="12" r="10"></circle>
                        <line x1="15" y1="9" x2="9" y2="15"></line>
                        <line x1="9" y1="9" x2="15" y2="15"></line>
                      </svg>
                    </button>
                  </div>
                ))}
              </div>
              <div class={styles.addRow}>
                <input
                  class={styles.textInput}
                  type="text"
                  placeholder="Nome da Etapa"
                  bind:value={newEtapa}
                  disabled={isSaving.value}
                  onKeyDown$={(e) => {
                    if ((e as KeyboardEvent).key === "Enter") {
                      addEtapa();
                    }
                  }}
                />
                <button class={styles.addBtn} onClick$={addEtapa} disabled={isSaving.value}>
                  <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                    <line x1="12" y1="5" x2="12" y2="19"></line>
                    <line x1="5" y1="12" x2="19" y2="12"></line>
                  </svg>
                  <span class={styles.separator}>|</span>
                  <span>Adicionar</span>
                </button>
              </div>
            </div>

            <div class={styles.fieldGroup}>
              <label class={styles.fieldLabel}>Datas</label>
              <div class={styles.itemList} style={{ maxHeight: "70px", overflowY: "auto", paddingRight: "8px" }}>
                {datas.value.length === 0 && (
                  <div class={styles.emptyHint}>Nenhuma data adicionada.</div>
                )}
                {datas.value.map((d, idx) => (
                  <div class={styles.listRow} key={idx}>
                    <span>
                      {d.date} - {d.description}
                    </span>
                    <button class={styles.removeBtn} onClick$={() => removeData(idx)} disabled={isSaving.value} aria-label="Remover">
                      <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                        <circle cx="12" cy="12" r="10"></circle>
                        <line x1="15" y1="9" x2="9" y2="15"></line>
                        <line x1="9" y1="9" x2="15" y2="15"></line>
                      </svg>
                    </button>
                  </div>
                ))}
              </div>
              <div class={styles.addRow}>
                <input
                  class={styles.textInput}
                  type="text"
                  placeholder="Nome da Data"
                  bind:value={newDataDescription}
                  disabled={isSaving.value}
                />
                <input
                  class={styles.dateInput}
                  type="date"
                  bind:value={newDataDate}
                  disabled={isSaving.value}
                />
                <button class={styles.addBtn} onClick$={addData} disabled={isSaving.value}>
                  <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                    <line x1="12" y1="5" x2="12" y2="19"></line>
                    <line x1="5" y1="12" x2="19" y2="12"></line>
                  </svg>
                  <span class={styles.separator}>|</span>
                  <span>Adicionar</span>
                </button>
              </div>
            </div>
          </div>

          {/* Right column - Filas */}
          <div class={styles.rightCol}>
            <h3 class={styles.colTitle}>Cadastro de FILAS</h3>

            <div class={styles.subGroup}>
              <label class={styles.fieldLabel}>Disponíveis</label>
              <div class={styles.filasList} style={{ maxHeight: "250px", overflowY: "auto", paddingRight: "8px" }}>
                {availableFilas.value.map((fila) => (
                  <div class={styles.filaRow} key={fila}>
                    <label class={styles.checkRow}>
                      <input
                        type="checkbox"
                        checked={selectedFilas.value.includes(fila)}
                        onChange$={() => toggleFila(fila)}
                        disabled={isSaving.value}
                      />
                      <span style={{ color: FILA_COLORS[fila] || "#2b3674", fontWeight: 500 }}>
                        {fila}
                      </span>
                    </label>
                  </div>
                ))}
              </div>
            </div>

            <div class={styles.subGroup}>
              <label class={styles.fieldLabel}>Adicionar</label>
              <div class={styles.addRow}>
                <input
                  class={styles.textInput}
                  type="text"
                  placeholder="Nome"
                  bind:value={newFilaName}
                  disabled={isSaving.value}
                  onKeyDown$={(e) => {
                    if ((e as KeyboardEvent).key === "Enter") {
                      addFila();
                    }
                  }}
                />
                <button class={styles.addBtn} onClick$={addFila} disabled={isSaving.value}>
                  <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                    <line x1="12" y1="5" x2="12" y2="19"></line>
                    <line x1="5" y1="12" x2="19" y2="12"></line>
                  </svg>
                  <span class={styles.separator}>|</span>
                  <span>Adicionar</span>
                </button>
              </div>
            </div>
          </div>
        </div>
      </div>

      {/* Modal de Seleção de Empresa */}
      <CompanySelectModal
        isOpen={isCompanyModalOpen.value}
        onClose$={() => isCompanyModalOpen.value = false}
        onSelect$={(selectedBusinessId, selectedBusinessName) => {
          businessId.value = selectedBusinessId;
          business.value = selectedBusinessName;
          isCompanyModalOpen.value = false;
        }}
      />
    </div>
  );
});
