import { component$, useSignal, useTask$, type PropFunction, $ } from "@builder.io/qwik";
import styles from "./add-company-modal.module.css";

const API_URL = "http://localhost:8080";

const formatCNPJ = (value: string) => {
  let v = value.replace(/\D/g, "");
  if (v.length > 14) v = v.substring(0, 14);
  v = v.replace(/^(\d{2})(\d)/, "$1.$2");
  v = v.replace(/^(\d{2})\.(\d{3})(\d)/, "$1.$2.$3");
  v = v.replace(/\.(\d{3})(\d)/, ".$1/$2");
  v = v.replace(/(\d{4})(\d)/, "$1-$2");
  return v;
};

const formatPhone = (value: string) => {
  let v = value.replace(/\D/g, ""); // Remove tudo o que não é dígito
  if (v.length > 11) v = v.substring(0, 11); // 11 dígitos
  
  // ()
  v = v.replace(/^(\d{2})(\d)/g, "($1) $2"); 
  // -
  v = v.replace(/(\d)(\d{4})$/, "$1-$2"); 
  
  return v;
};

const SITUATION_COLORS: Record<string, string> = {
  ativo: "#26c281",      // Verde
  pendente: "#fca120",   // Laranja/Amarelo
  desativado: "#e74c3c", // Vermelho
};

export interface BusinessData {
  id?: string;
  name?: string;
  cnpj?: string;
  phone?: string | null;
  address?: string | null;
  email?: string;
  situation?: string;
}

export interface AddCompanyModalProps {
  isOpen: boolean;
  onClose$: PropFunction<() => void>;
  editingBusiness?: BusinessData | null; // ← null = criação, objeto = edição
}

export default component$<AddCompanyModalProps>(({ isOpen, onClose$, editingBusiness }) => {
  const nome      = useSignal("");
  const cnpj      = useSignal("");
  const phone     = useSignal("");
  const endereco  = useSignal("");
  const email = useSignal("");
  //const responsavel = useSignal("");
  const situation = useSignal("ativo");

  const isSaving  = useSignal(false);
  const errorMsg  = useSignal("");

  const isEditing = !!editingBusiness?.id;

  // Preenche os campos quando abre em modo edição
  useTask$(({ track }) => {
    track(() => editingBusiness);
    if (editingBusiness?.id) {
      nome.value      = editingBusiness.name ?? "";
      cnpj.value      = formatCNPJ(editingBusiness.cnpj ?? "");
      phone.value     = formatPhone(editingBusiness.phone ?? "");
      endereco.value  = editingBusiness.address ?? "";
      email.value = editingBusiness.email ?? "";
      //responsavel.value = editingBusiness.responsavel ?? "";
      situation.value = editingBusiness.situation ?? "ativo";
    } else {
      nome.value      = "";
      cnpj.value      = "";
      phone.value     = "";
      endereco.value  = "";
      email.value     = "";
      //responsavel.value = "";
      situation.value = "ativo";
    }
  });

  const handleSave = $(async () => {
    if (!nome.value || !cnpj.value) {
      errorMsg.value = "Nome e CNPJ são obrigatórios!";
      return;
    }

    isSaving.value = true;
    errorMsg.value = "";

    try {
      const token = localStorage.getItem("accessToken") ?? sessionStorage.getItem("accessToken");

      const payload = {
        name:      nome.value,
        cnpj:      cnpj.value.replace(/\D/g, ""), // Retorna apenas números para API (Sem formatação)
        phone:     phone.value.replace(/\D/g, ""), // Retorna apenas números para API (Sem formatação)
        email:     email.value,
        address:   endereco.value,
        situation: situation.value,
      };

      // PUT se edição, POST se criação
      const url    = isEditing ? `${API_URL}/business/${editingBusiness!.id}` : `${API_URL}/business`;
      const method = isEditing ? "PUT" : "POST";

      const res = await fetch(url, {
        method,
        headers: {
          "Content-Type": "application/json",
          ...(token ? { Authorization: `Bearer ${token}` } : {}),
        },
        body: JSON.stringify(payload),
      });

      if (!res.ok) throw new Error(`Erro ao salvar: ${res.status}`);

      nome.value = "";
      cnpj.value = "";
      email.value = "";
      endereco.value = "";
      phone.value = "";
      //responsavel.value = "";
      situation.value = "ativo";

      onClose$();
      window.location.reload();

    } catch (e: any) {
      errorMsg.value = e.message;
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
              <svg viewBox="0 0 24 24" fill="none" width="28" height="28" stroke="white" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round">
                <rect x="4" y="2" width="16" height="20" rx="2" ry="2"></rect>
                <path d="M9 22v-4h6v4"></path>
                <path d="M8 6h.01"/><path d="M16 6h.01"/><path d="M12 6h.01"/>
                <path d="M12 10h.01"/><path d="M12 14h.01"/><path d="M16 10h.01"/>
                <path d="M16 14h.01"/><path d="M8 10h.01"/><path d="M8 14h.01"/>
              </svg>
            </div>
            {/* Título muda conforme o modo */}
            <h2 class={styles.title}>
              {isEditing ? "Editar Empresa" : "Adicionar Empresa"}
            </h2>
          </div>
          <div class={styles.headerRight}>
            <button class={styles.btnSalvar} onClick$={handleSave} disabled={isSaving.value}>
              <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" class={styles.saveIcon}>
                <path d="M19 21H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h11l5 5v11a2 2 0 0 1-2 2z"></path>
                <polyline points="17 21 17 13 7 13 7 21"></polyline>
                <polyline points="7 3 7 8 15 8"></polyline>
              </svg>
              <span class={styles.separator}>|</span>
              <span>{isSaving.value ? "Salvando..." : "Salvar"}</span>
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

            {errorMsg.value && (
              <div style={{ color: "red", marginBottom: "1rem", fontSize: "0.9rem" }}>
                {errorMsg.value}
              </div>
            )}

            <div class={styles.inputGroup}>
              {/* Nome */}
              <div class={styles.inputWrapper}>
                <input type="text" placeholder="Nome" class={styles.inputField}
                  bind:value={nome} disabled={isSaving.value} />
                {nome.value && (
                  <button class={styles.clearBtn} onClick$={() => nome.value = ""} disabled={isSaving.value}>
                    <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round">
                      <circle cx="12" cy="12" r="10"></circle>
                      <line x1="15" y1="9" x2="9" y2="15"></line>
                      <line x1="9" y1="9" x2="15" y2="15"></line>
                    </svg>
                  </button>
                )}
              </div>

              <div class={styles.row}>
                {/* CNPJ */}
                <div class={styles.inputWrapper}>
                  <input type="text" maxLength={18} placeholder="CNPJ" class={styles.inputField}
                    value={cnpj.value}
                    onInput$={(e: Event) => {
                      const target = e.target as HTMLInputElement;
                      const formatted = formatCNPJ(target.value);
                      target.value = formatted; // Força a atualização no DOM evitando que letras fiquem presas
                      cnpj.value = formatted;
                    }}
                    disabled={isSaving.value} />
                  {cnpj.value && (
                    <button class={styles.clearBtn} onClick$={() => cnpj.value = ""} disabled={isSaving.value}>
                      <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round">
                        <circle cx="12" cy="12" r="10"></circle>
                        <line x1="15" y1="9" x2="9" y2="15"></line>
                        <line x1="9" y1="9" x2="15" y2="15"></line>
                      </svg>
                    </button>
                  )}
                </div>

                {/* Telefone */}
                <div class={styles.inputWrapper}>
                  <input 
                    type="text" 
                    maxLength={15} 
                    placeholder="Telefone" 
                    class={styles.inputField}
                    value={phone.value}
                    onInput$={(e: Event) => {
                      const target = e.target as HTMLInputElement;
                      const formatted = formatPhone(target.value);
                      target.value = formatted; // Força a atualização no DOM
                      phone.value = formatted;
                    }}
                    disabled={isSaving.value} 
                  />
                  {phone.value && (
                    <button class={styles.clearBtn} onClick$={() => phone.value = ""} disabled={isSaving.value}>
                      <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round">
                        <circle cx="12" cy="12" r="10"></circle>
                        <line x1="15" y1="9" x2="9" y2="15"></line>
                        <line x1="9" y1="9" x2="15" y2="15"></line>
                      </svg>
                    </button>
                  )}
                </div>
              </div>

              {/* Email */}
              <div class={styles.inputWrapper}>
                <input type="text" placeholder="Email" class={styles.inputField}
                  bind:value={email} disabled={isSaving.value} />
                {email.value && (
                  <button class={styles.clearBtn} onClick$={() => email.value = ""} disabled={isSaving.value}>
                    <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round">
                      <circle cx="12" cy="12" r="10"></circle>
                      <line x1="15" y1="9" x2="9" y2="15"></line>
                      <line x1="9" y1="9" x2="15" y2="15"></line>
                    </svg>
                  </button>
                )}
              </div>

              {/* Endereço */}
              <div class={styles.inputWrapper}>
                <input type="text" placeholder="Endereço" class={styles.inputField}
                  bind:value={endereco} disabled={isSaving.value} />
                {endereco.value && (
                  <button class={styles.clearBtn} onClick$={() => endereco.value = ""} disabled={isSaving.value}>
                    <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round">
                      <circle cx="12" cy="12" r="10"></circle>
                      <line x1="15" y1="9" x2="9" y2="15"></line>
                      <line x1="9" y1="9" x2="15" y2="15"></line>
                    </svg>
                  </button>
                )}
              </div>

              {/* Responsável */}
              {/*
              <div class={styles.inputWrapper}>
                <input type="text" placeholder="Responsável" class={styles.inputField}
                  bind:value={responsavel} disabled={isSaving.value} />
                <button class={styles.clearBtn} onClick$={() => responsavel.value = ""} disabled={isSaving.value}>
                  <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round">
                    <circle cx="12" cy="12" r="10"></circle>
                    <line x1="15" y1="9" x2="9" y2="15"></line>
                    <line x1="9" y1="9" x2="15" y2="15"></line>
                  </svg>
                </button>
              </div>
              */}
              
              {/* Situação */}
              <div class={styles.selectWrapper}>
                <select name="situation" class={styles.selectField}
                  value={situation.value}
                  onChange$={(e) => (situation.value = (e.target as HTMLSelectElement).value)}
                  disabled={isSaving.value}
                  style={{ color: SITUATION_COLORS[situation.value] || "#333", fontWeight: 600 }}
                >
                  <option value="ativo" style={{ color: SITUATION_COLORS["ativo"], fontWeight: 300 }}>Ativo</option>
                  <option value="pendente" style={{ color: SITUATION_COLORS["pendente"], fontWeight: 300 }}>Pendente</option>
                  <option value="desativado" style={{ color: SITUATION_COLORS["desativado"], fontWeight: 300 }}>Desativado</option>
                </select>
              </div>
            </div>
          </div>
        </div>
      </div>
    </div>
  );
});