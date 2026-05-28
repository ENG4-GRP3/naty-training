import type { Business } from "./types";

export interface EmpresaKpi {
  label: string;
  colorClass: string;         // classe CSS do card colorido
  icon: "building" | "check" | "calendar" | "alert";
  count: (list: Business[]) => number;
}

export const EMPRESA_KPI_CONFIG: EmpresaKpi[] = [
  {
    label: "Total de Empresas",
    colorClass: "kpiCardBlue",
    icon: "building",
    count: (list) => list.length,
  },
  {
    label: "Ativas",
    colorClass: "kpiCardGreen",
    icon: "check",
    count: (list) => list.filter((b) => b.situation === "ativo").length,
  },
  {
    label: "Pendentes",
    colorClass: "kpiCardOrange",
    icon: "calendar",
    count: (list) => list.filter((b) => b.situation === "pendente").length,
  },
  {
    label: "Desativadas",
    colorClass: "kpiCardRed",
    icon: "alert",
    count: (list) => list.filter((b) => b.situation === "desativado").length,
  },
];

export const FILTER_OPTIONS = ["todas", "ativo", "pendente", "desativado"] as const;
export type FilterOption = (typeof FILTER_OPTIONS)[number];