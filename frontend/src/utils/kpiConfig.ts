// Configuração centralizada dos KPI cards.
// Para adicionar/remover um card, basta editar este array.

export interface KpiConfig {
  label: string;
  color: string;
  statuses: string[];       // valores de status que este KPI contabiliza
  icon: "clock" | "alert" | "training" | "check" | "cancel";
}

export const KPI_CONFIG: KpiConfig[] = [
  {
    label: "Agendados",
    color: "#4baee8",
    statuses: ["agendado"],
    icon: "clock",
  },
  {
    label: "Pendentes",
    color: "#fca120",
    statuses: ["pendente"],
    icon: "alert",
  },
  {
    label: "Em treinamento",
    color: "#8b5cf6",
    statuses: ["em treinamento"],
    icon: "training",
  },
  {
    label: "Treinados",
    color: "#5edb32",
    statuses: ["concluido"],
    icon: "check",
  },
  // card de Cancelados:
  // {
  //   label: "Cancelados",
  //   color: "#ed5556",
  //   statuses: ["cancelado", "desativado"],
  //   icon: "cancel",
  // },
];

// Abas da tabela: ordem e labels
export const TABLE_TABS = [
  "Todas",
  "Agendadas",
  "Pendentes",
  "Em treinamento",
  "Treinadas",
  "Canceladas",
] as const;

export type TableTab = (typeof TABLE_TABS)[number];

// Mapa de aba: valores de status filtrados
export const TAB_STATUS_MAP: Record<string, string[]> = {
  Agendadas:        ["agendado"],
  Pendentes:        ["pendente"],
  "Em treinamento": ["em treinamento"],
  Treinadas:        ["concluido"],
  Canceladas:       ["cancelado"],
};