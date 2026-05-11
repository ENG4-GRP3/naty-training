import { component$, useSignal, useTask$, type PropFunction, $ } from "@builder.io/qwik";
import styles from "./add-user-modal.module.css";

const API_URL = "http://localhost:8080";

const SITUATION_COLORS: Record<string, string> = {
  ativo: "#26c281",
  inativo: "#e74c3c",
};

export interface UserData {
  id?: string;
  name?: string;
  password?: number;
  email?: string;
  phone?: string;
  active?: "ativo" | "inativo";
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
  const active   = useSignal<"ativo" | "inativo">("ativo");

  const isSaving = useSignal(false);
  const errorMsg = useSignal("");

  const isEditing = !!editingUser?.id;

  useTask$(({ track }) => {
    track(() => editingUser);
    if (editingUser?.id) {
      name.value     = editingUser.name ?? "";
      password.value = "";
      email.value    = editingUser.email ?? "";
      phone.value    = editingUser.phone ?? "";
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
    if (!name.value || !password.value) {
      errorMsg.value = "Nome e senha são obrigatórios!";
      return;
    }

    const passwordNum = parseInt(password.value);
    if (isNaN(passwordNum)) {
      errorMsg.value = "Senha deve ser um número!";
      return;
    }

    isSaving.value = true;
    errorMsg.value = "";

    try {
      const token = localStorage.getItem("accessToken") ?? sessionStorage.getItem("accessToken");

      const payload = {
        name:     name.value,
        password: passwordNum,
        email:    email.value,
        phone:    phone.value,
        active:   active.value,
      };

      const url    = isEditing ? `${API_URL}/user/${editingUser!.id}` : `${API_URL}/user`;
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
                <input type="password" placeholder="Senha" class={styles.inputField}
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

              <div class={styles.row}>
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
                <input type="text" placeholder="Telefone" class={styles.inputField}
                  bind:value={phone} disabled={isSaving.value} />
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
                  <option value="ativo"   style={{ color: SITUATION_COLORS["ativo"],   fontWeight: 300 }}>Ativo</option>
                  <option value="inativo" style={{ color: SITUATION_COLORS["inativo"], fontWeight: 300 }}>Inativo</option>
                </select>
              </div>

            </div>
          </div>
        </div>
      </div>
    </div>
  );
});