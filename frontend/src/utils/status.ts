// Mapeamento centralizado de status → cor
const STATUS_COLOR_MAP: Array<{ match: string; color: string }> = [
  { match: "todas",          color: "#0800ff" },
  { match: "concluido",      color: "#5edb32" },
  { match: "treinadas",      color: "#5edb32" },
  { match: "em treinamento", color: "#8b5cf6" },
  { match: "agendado",       color: "#4baee8" },
  { match: "agendadas",      color: "#4baee8" },
  { match: "pendente",       color: "#fca120" },
  { match: "cancelado",      color: "#fc202b" },
  { match: "canceladas",     color: "#fc202b" },
];

export const getStatusColor = (status: string): string => {
  const s = status?.toLowerCase() ?? "";
  return STATUS_COLOR_MAP.find((entry) => s.includes(entry.match))?.color ?? "#718096";
};

// 10% de opacidade — usado no background das abas ativas
export const getStatusBgColor = (status: string): string =>
  `${getStatusColor(status)}1A`;

// 15% de opacidade — usado no hover das abas ativas
export const getStatusHoverBgColor = (status: string): string =>
  `${getStatusColor(status)}26`;