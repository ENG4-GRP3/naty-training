import { component$ } from "@builder.io/qwik";
import type { KpiConfig } from "../../utils/kpiConfig";

interface Props {
  icon: KpiConfig["icon"];
}

export const KpiIcon = component$<Props>(({ icon }) => {
  const base = {
    width: "24",
    height: "24",
    viewBox: "0 0 24 24",
    fill: "none",
    stroke: "white",
    "stroke-width": "2",
    "stroke-linecap": "round" as const,
    "stroke-linejoin": "round" as const,
  };

  if (icon === "clock") {
    return (
      <svg {...base}>
        <circle cx="12" cy="12" r="10" />
        <polyline points="12 6 12 12 16 14" />
      </svg>
    );
  }

  if (icon === "check") {
    return (
      <svg {...base}>
        <path d="M22 11.08V12a10 10 0 1 1-5.93-9.14" />
        <polyline points="22 4 12 14.01 9 11.01" />
      </svg>
    );
  }

  if (icon === "cancel") {
    return (
      <svg {...base}>
        <circle cx="12" cy="12" r="10" />
        <line x1="15" y1="9" x2="9" y2="15" />
        <line x1="9" y1="9" x2="15" y2="15" />
      </svg>
    );
  }
  
  // "alert" e "training" compartilham o mesmo ícone
  return (
    <svg {...base}>
      <circle cx="12" cy="12" r="10" />
      <line x1="12" y1="8" x2="12" y2="12" />
      <line x1="12" y1="16" x2="12.01" y2="16" />
    </svg>
  );
});