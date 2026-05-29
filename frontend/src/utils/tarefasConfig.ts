import type { TaskStatus } from "../components/task-modal/task-modal";

// ─── Tipos ────────────────────────────────────────────────────────────────────

export interface TaskRow {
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

export interface Column {
  key: TaskStatus;
  label: string;
}

// ─── Kanban ───────────────────────────────────────────────────────────────────

export const STATUS_FLOW: TaskStatus[] = [
  "pendente",
  "agendado",
  "em treinamento",
  "concluido",
  "cancelado",
];

export const COLUMNS: Column[] = [
  { key: "pendente",        label: "Pendente"         },
  { key: "agendado",        label: "Ag. Treinamento"  },
  { key: "em treinamento",  label: "Em Treinamento"   },
  { key: "concluido",       label: "Treinado"         },
];

// ─── Cores das filas ──────────────────────────────────────────────────────────

export const FILA_COLORS: Record<string, string> = {
  Analista:       "#26c281",
  Suporte:        "#c9bd2f",
  Administrador:  "#c0392b",
  Master:         "#3b5cdc",
  Comercial:      "#3498db",
};

// ─── Formatadores locais ──────────────────────────────────────────────────────

/** Formata uma ISO date string para dd/mm/aaaa (pt-BR). */
export const formatDate = (raw: string | null): string => {
  if (!raw) return "";
  const d = new Date(raw);
  if (isNaN(d.getTime())) return raw;
  return d.toLocaleDateString("pt-BR");
};