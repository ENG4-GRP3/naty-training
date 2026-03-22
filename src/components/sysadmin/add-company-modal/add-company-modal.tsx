import { component$, useSignal, type PropFunction } from "@builder.io/qwik";
import styles from "./add-company-modal.module.css";

export interface AddCompanyModalProps {
  isOpen: boolean;
  onClose$: PropFunction<() => void>;
}

export const AddCompanyModal = component$<AddCompanyModalProps>(({ isOpen, onClose$ }) => {
  const nome = useSignal("");
  const cnpj = useSignal("");
  const endereco = useSignal("");
  const responsavel = useSignal("");

  if (!isOpen) return null;

  return (
    <div class={styles.overlay}>
      <div class={styles.modal}>
        {/* Header */}
        <div class={styles.header}>
          <div class={styles.headerLeft}>
            <div class={styles.iconWrapper}>
              {/* Business / Company Icon */}
              <svg viewBox="0 0 24 24" fill="none" width="28" height="28" stroke="white" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round">
                <rect x="4" y="2" width="16" height="20" rx="2" ry="2"></rect>
                <path d="M9 22v-4h6v4"></path>
                <path d="M8 6h.01"></path>
                <path d="M16 6h.01"></path>
                <path d="M12 6h.01"></path>
                <path d="M12 10h.01"></path>
                <path d="M12 14h.01"></path>
                <path d="M16 10h.01"></path>
                <path d="M16 14h.01"></path>
                <path d="M8 10h.01"></path>
                <path d="M8 14h.01"></path>
              </svg>
            </div>
            <h2 class={styles.title}>Adicionar Empresa</h2>
          </div>
          <div class={styles.headerRight}>
            <button class={styles.btnSalvar}>
              <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" class={styles.saveIcon}>
                <path d="M19 21H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h11l5 5v11a2 2 0 0 1-2 2z"></path>
                <polyline points="17 21 17 13 7 13 7 21"></polyline>
                <polyline points="7 3 7 8 15 8"></polyline>
              </svg>
              <span class={styles.separator}>|</span> 
              <span>Salvar</span>
            </button>
            <button class={styles.btnClose} onClick$={onClose$}>
              <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                <line x1="18" y1="6" x2="6" y2="18"></line>
                <line x1="6" y1="6" x2="18" y2="18"></line>
              </svg>
            </button>
          </div>
        </div>

        {/* Form Body */}
        <div class={styles.body}>
          <div class={styles.formSection}>
            <h3 class={styles.sectionTitle}>Dados</h3>
            <div class={styles.inputGroup}>
              {/* Nome Field */}
              <div class={styles.inputWrapper}>
                <input 
                  type="text" 
                  placeholder="Nome" 
                  class={styles.inputField} 
                  bind:value={nome}
                />
                <button class={styles.clearBtn} onClick$={() => nome.value = ""}>
                   <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round">
                     <circle cx="12" cy="12" r="10"></circle>
                     <line x1="15" y1="9" x2="9" y2="15"></line>
                     <line x1="9" y1="9" x2="15" y2="15"></line>
                   </svg>
                </button>
              </div>

              {/* CNPJ Field */}
              <div class={styles.inputWrapper}>
                <input 
                  type="text" 
                  placeholder="CNPJ" 
                  class={styles.inputField}
                  bind:value={cnpj}
                />
                <button class={styles.clearBtn} onClick$={() => cnpj.value = ""}>
                   <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round">
                     <circle cx="12" cy="12" r="10"></circle>
                     <line x1="15" y1="9" x2="9" y2="15"></line>
                     <line x1="9" y1="9" x2="15" y2="15"></line>
                   </svg>
                </button>
              </div>

              {/* Endereço Field */}
              <div class={styles.inputWrapper}>
                <input 
                  type="text" 
                  placeholder="Endereço" 
                  class={styles.inputField}
                  bind:value={endereco}
                />
                <button class={styles.clearBtn} onClick$={() => endereco.value = ""}>
                   <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round">
                     <circle cx="12" cy="12" r="10"></circle>
                     <line x1="15" y1="9" x2="9" y2="15"></line>
                     <line x1="9" y1="9" x2="15" y2="15"></line>
                   </svg>
                </button>
              </div>

              {/* Responsável Field */}
              <div class={styles.inputWrapper}>
                <input 
                  type="text" 
                  placeholder="Responsável" 
                  class={styles.inputField}
                  bind:value={responsavel}
                />
                <button class={styles.clearBtn} onClick$={() => responsavel.value = ""}>
                   <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round">
                     <circle cx="12" cy="12" r="10"></circle>
                     <line x1="15" y1="9" x2="9" y2="15"></line>
                     <line x1="9" y1="9" x2="15" y2="15"></line>
                   </svg>
                </button>
              </div>

            </div>
          </div>
        </div>
      </div>
    </div>
  );
});
