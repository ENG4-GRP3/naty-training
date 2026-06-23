import { component$, useSignal, useTask$, type PropFunction, $ } from "@builder.io/qwik";
import styles from "./add-user-modal.module.css";
import { apiFetch, API_URL } from "../../utils/api";
import { formatPhone } from "../../utils/formatters";

const SITUATION_COLORS: Record<string, string> = {
  ativo: "#5edb32",
  desativado: "#fc202b",
};

const onlyDigits = (value: string) => value.replace(/\D/g, "");

const isValidEmail = (value: string) =>
  /^[^\s@]+@[^\s@]+\.[^\s@]{2,}$/.test(value.trim());

export interface UserData {
  id?: string;
  name?: string;
  password?: string;
  email?: string;
  phone?: string;
  active?: "ativo" | "desativado";
}

export interface AddUserModalProps {
  isOpen: boolean;
  onClose$: PropFunction<() => void>;
  editingUser?: UserData | null;
}

export default component$<AddUserModalProps>(({ isOpen, onClose$, editingUser }) => {
  const name     = useSignal("");
  const password = useSignal("");
  const email    = useSignal("");
  const phone    = useSignal("");
  const active   = useSignal<"ativo" | "desativado">("ativo");

  const isSaving = useSignal(false);
  const errorMsg = useSignal("");

  const isEditing = !!editingUser?.id;

  useTask$(({ track }) => {
    track(() => editingUser);
    if (editingUser?.id) {
      name.value     = editingUser.name ?? "";
      password.value = "";
      email.value    = (editingUser.email ?? "").trim().toLowerCase();
      phone.value    = formatPhone(editingUser.phone ?? "");
      active.value   = editingUser.active ?? "ativo";
    } else {
      name.value     = "";
      password.value = "";
      email.value    = "";
      phone.value    = "";
      active.value   = "ativo";
    }
  });

  const handleSave = $(async () => {
    const cleanEmail = email.value.trim().toLowerCase();
    const cleanPhone = onlyDigits(phone.value);

    // Senha só é obrigatória na criação; no edit, vazio = "não alterar senha"
    if (!name.value.trim() || !cleanEmail || !cleanPhone || (!isEditing && !password.value)) {
      errorMsg.value = "Nome, email, telefone e senha são obrigatórios!";
      return;
    }

    if (!isValidEmail(cleanEmail)) {
      errorMsg.value = "Informe um email valido. Exemplo: usuario@gmail.com";
      return;
    }

    if (cleanPhone.length !== 10 && cleanPhone.length !== 11) {
      errorMsg.value = "Informe um telefone valido com DDD.";
      return;
    }

    isSaving.value = true;
    errorMsg.value = "";

    try {
      const payload: Record<string, unknown> = {
        name:   name.value.trim(),
        email:  cleanEmail,
        phone:  cleanPhone,
        active: active.value,
      };

      // Evita sobrescrever a senha existente com vazio ao editar
      if (password.value) {
        payload.password = password.value;
      }

      const url    = isEditing ? `${API_URL}/person/${editingUser!.id}` : `${API_URL}/person`;
      const method = isEditing ? "PUT" : "POST";

      const res = await apiFetch(url, {
        method,
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify(payload),
      });

      if (!res.ok) throw new Error(`Erro ao salvar: ${res.status}`);

      name.value     = "";
      password.value = "";
      email.value    = "";
      phone.value    = "";
      active.value   = "ativo";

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
                <circle cx="12" cy="7" r="4"></circle>
                <path d="M20 21v-2a4 4 0 0 0-4-4H8a4 4 0 0 0-4 4v2"></path>
              </svg>
            </div>
            <h2 class={styles.title}>
              {isEditing ? "Editar Usuário" : "Adicionar Usuário"}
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

        {/* Body */}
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
                  bind:value={name} disabled={isSaving.value} />
                {name.value && (
                  <button class={styles.clearBtn} onClick$={() => name.value = ""} disabled={isSaving.value}>
                    <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round">
                      <circle cx="12" cy="12" r="10"></circle>
                      <line x1="15" y1="9" x2="9" y2="15"></line>
                      <line x1="9" y1="9" x2="15" y2="15"></line>
                    </svg>
                  </button>
                )}
              </div>

              {/* Senha */}
              <div class={styles.inputWrapper}>
                <input type="password" placeholder={isEditing ? "Nova senha (opcional)" : "Senha"} class={styles.inputField}
                  bind:value={password} disabled={isSaving.value} />
                {password.value && (
                  <button class={styles.clearBtn} onClick$={() => password.value = ""} disabled={isSaving.value}>
                    <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round">
                      <circle cx="12" cy="12" r="10"></circle>
                      <line x1="15" y1="9" x2="9" y2="15"></line>
                      <line x1="9" y1="9" x2="15" y2="15"></line>
                    </svg>
                  </button>
                )}
              </div>

              {/* Email + Telefone */}
              <div class={styles.row}>
                <div class={styles.inputWrapper}>
                  <input
                    type="email"
                    placeholder="Email"
                    class={styles.inputField}
                    value={email.value}
                    onInput$={(e) => (email.value = (e.target as HTMLInputElement).value.trim().toLowerCase())}
                    disabled={isSaving.value}
                  />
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
                <div class={styles.inputWrapper}>
                  <input
                    type="tel"
                    placeholder="Telefone"
                    class={styles.inputField}
                    value={phone.value}
                    maxLength={15}
                    onInput$={(e) => {
                      const target = e.target as HTMLInputElement;
                      const formatted = formatPhone(target.value);
                      target.value = formatted;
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

              {/* Situação */}
              <div class={styles.selectWrapper}>
                <select
                  name="active"
                  class={styles.selectField}
                  value={active.value}
                  onChange$={(e) => (active.value = (e.target as HTMLSelectElement).value as any)}
                  disabled={isSaving.value}
                  style={{ color: SITUATION_COLORS[active.value] || "#333", fontWeight: 600 }}
                >
                  <option value="ativo"      style={{ color: SITUATION_COLORS["ativo"] }}>Ativo</option>
                  <option value="desativado" style={{ color: SITUATION_COLORS["desativado"] }}>Desativado</option>
                </select>
              </div>

            </div>
          </div>
        </div>
      </div>
    </div>
  );
});