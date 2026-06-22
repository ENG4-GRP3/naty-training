import { component$, useSignal, useTask$, type PropFunction, $, useComputed$ } from "@builder.io/qwik";
import styles from "./date-filter-modal.module.css";

export interface DateFilterModalProps {
  isOpen: boolean;
  activeFilter?: { start: string; end: string } | null; 
  onClose$: PropFunction<() => void>;
  onApply$: PropFunction<(startDate: string, endDate: string) => void | Promise<void>>;
}

const parseDateString = (dateStr?: string): Date | null => {
  if (!dateStr) return null;
  const [y, m, d] = dateStr.split('-');
  return new Date(Number(y), Number(m) - 1, Number(d));
};

const formatDateString = (d: Date): string => {
  const y = d.getFullYear();
  const m = String(d.getMonth() + 1).padStart(2, '0');
  const day = String(d.getDate()).padStart(2, '0');
  return `${y}-${m}-${day}`;
};

export default component$<DateFilterModalProps>(({ isOpen, activeFilter, onClose$, onApply$ }) => {
  const currentMonth = useSignal(new Date());
  const startDate = useSignal<Date | null>(null);
  const endDate = useSignal<Date | null>(null);
  const errorMsg = useSignal("");
  const isApplying = useSignal(false);

  useTask$(({ track }) => {
    track(() => isOpen);
    if (isOpen) {
      const parsedStart = parseDateString(activeFilter?.start);
      const parsedEnd = parseDateString(activeFilter?.end);
      
      startDate.value = parsedStart;
      endDate.value = parsedEnd;
      errorMsg.value = "";
      isApplying.value = false;

      if (parsedStart) {
        currentMonth.value = new Date(parsedStart.getFullYear(), parsedStart.getMonth(), 1);
      } else {
        currentMonth.value = new Date();
      }
    }
  });

  const daysInMonth = useComputed$(() => {
    const year = currentMonth.value.getFullYear();
    const month = currentMonth.value.getMonth();
    return new Date(year, month + 1, 0).getDate();
  });

  const firstDayOfMonth = useComputed$(() => {
    const year = currentMonth.value.getFullYear();
    const month = currentMonth.value.getMonth();
    return new Date(year, month, 1).getDay();
  });

  const monthName = useComputed$(() => {
    return currentMonth.value.toLocaleDateString('pt-BR', { month: 'long', year: 'numeric' });
  });

  const nextMonth = $(() => {
    currentMonth.value = new Date(currentMonth.value.getFullYear(), currentMonth.value.getMonth() + 1, 1);
  });

  const prevMonth = $(() => {
    currentMonth.value = new Date(currentMonth.value.getFullYear(), currentMonth.value.getMonth() - 1, 1);
  });

  const selectDate = $((day: number) => {
    errorMsg.value = "";
    const selected = new Date(currentMonth.value.getFullYear(), currentMonth.value.getMonth(), day);
    
    if (!startDate.value || (startDate.value && endDate.value)) {
      startDate.value = selected;
      endDate.value = null;
    } else if (selected < startDate.value) {
      startDate.value = selected;
    } else {
      endDate.value = selected;
    }
  });

  const handleApply = $(async () => {
    isApplying.value = true;
    try {
      if (!startDate.value && !endDate.value) {
        await onApply$("","");
      } else {
        const startStr = startDate.value ? formatDateString(startDate.value) : "";
        const endStr = endDate.value ? formatDateString(endDate.value) : startStr;
        await onApply$(startStr, endStr);
      }
    } finally {
      isApplying.value = false;
      onClose$();
    }
  });

  const handleClear = $(() => {
    startDate.value = null;
    endDate.value = null;
    onApply$("","");
  });

  if (!isOpen) return null;

  return (
    <div class={styles.overlay}>
      <div class={styles.modal}>
        <div class={styles.header}>
          <div class={styles.headerLeft}>
            <div class={styles.iconWrapper}>
              <svg viewBox="0 0 24 24" fill="none" width="28" height="28" stroke="white" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                <rect x="3" y="4" width="18" height="18" rx="2" ry="2"></rect>
                <line x1="16" y1="2" x2="16" y2="6"></line>
                <line x1="8" y1="2" x2="8" y2="6"></line>
                <line x1="3" y1="10" x2="21" y2="10"></line>
              </svg>
            </div>
            <h2 class={styles.title}>Filtrar Período</h2>
          </div>
          <div class={styles.headerRight}>
            
            <button class={styles.btnSalvar} onClick$={handleApply} disabled={isApplying.value}>
              {isApplying.value ? (
                <div class={styles.spinner}></div>
              ) : (
                <>
                  <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" class={styles.saveIcon}>
                    <polyline points="20 6 9 17 4 12"></polyline>
                  </svg>
                  <span class={styles.btnSalvarText}>Aplicar</span>
                </>
              )}
            </button>

            <button class={styles.btnClose} onClick$={onClose$} disabled={isApplying.value}>
              <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                <line x1="18" y1="6" x2="6" y2="18"></line>
                <line x1="6" y1="6" x2="18" y2="18"></line>
              </svg>
            </button>
          </div>
        </div>

        <div class={styles.formSection}>
          <div class={styles.sectionHeader}>
            <h3 class={styles.sectionTitle}>Selecione o intervalo</h3>
            
            {(startDate.value || endDate.value) && (
              <div class={styles.selectedDatesBadge}>
                <span class={styles.selectedDatesText}>
                  {startDate.value ? startDate.value.toLocaleDateString('pt-BR') : "__/__/____"} 
                  {" até "} 
                  {endDate.value ? endDate.value.toLocaleDateString('pt-BR') : "__/__/____"}
                </span>
                <button class={styles.clearBadgeBtn} onClick$={handleClear} title="Limpar seleção">
                  <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                    <line x1="18" y1="6" x2="6" y2="18"></line>
                    <line x1="6" y1="6" x2="18" y2="18"></line>
                  </svg>
                </button>
              </div>
            )}
          </div>

          {errorMsg.value && (
            <div style={{ color: "red", marginBottom: "1rem", fontSize: "0.9rem", textAlign: "center" }}>
              {errorMsg.value}
            </div>
          )}

          <div class={styles.calendarContainer}>
            <div class={styles.calendarHeader}>
              <button onClick$={prevMonth} class={styles.arrowBtn}>
                <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                  <polyline points="15 18 9 12 15 6"></polyline>
                </svg>
              </button>
              <span class={styles.monthTitle}>{monthName.value}</span>
              <button onClick$={nextMonth} class={styles.arrowBtn}>
                <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                  <polyline points="9 18 15 12 9 6"></polyline>
                </svg>
              </button>
            </div>
            
            <div class={styles.weekDays}>
              {['Dom', 'Seg', 'Ter', 'Qua', 'Qui', 'Sex', 'Sáb'].map(d => <span key={d}>{d}</span>)}
            </div>
            
            <div class={styles.daysGrid}>
              {Array.from({ length: firstDayOfMonth.value }).map((_, i) => <div key={`empty-${i}`} />)}
              {Array.from({ length: daysInMonth.value }).map((_, i) => {
                const day = i + 1;
                const currentDateObj = new Date(currentMonth.value.getFullYear(), currentMonth.value.getMonth(), day);
                
                let isSelected = false;
                let isInRange = false;
                let isStart = false;
                let isEnd = false;

                if (startDate.value && currentDateObj.getTime() === startDate.value.getTime()) {
                  isSelected = true;
                  isStart = true;
                }
                if (endDate.value && currentDateObj.getTime() === endDate.value.getTime()) {
                  isSelected = true;
                  isEnd = true;
                }
                if (startDate.value && endDate.value && currentDateObj > startDate.value && currentDateObj < endDate.value) {
                  isInRange = true;
                }

                return (
                  <button
                    key={day}
                    onClick$={() => selectDate(day)}
                    class={[
                      styles.dayBtn, 
                      isSelected ? styles.selectedDay : "", 
                      isInRange ? styles.inRangeDay : "",
                      isStart && endDate.value ? styles.rangeStart : "",
                      isEnd ? styles.rangeEnd : ""
                    ].join(" ")}
                  >
                    {day}
                  </button>
                );
              })}
            </div>
          </div>
        </div>
      </div>
    </div>
  );
});