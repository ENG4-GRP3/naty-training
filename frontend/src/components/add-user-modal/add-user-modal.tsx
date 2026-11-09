import { component$, useSignal, useTask$, useVisibleTask$, type PropFunction, $ } from "@builder.io/qwik";
import styles from "./add-user-modal.module.css";
import { apiFetch, API_URL, readErrorMessage } from "../../utils/api";
import { formatPhone } from "../../utils/formatters";
import { isAdmin, ROLE_LABELS, toRoleChoice, type RoleChoice } from "../../utils/session";

const SITUATION_COLORS: Record<string, string> = {
  ativo: "#5edb32",
  desativado: "#fc202b",
};

const onlyDigits = (value: string) => value.replace(/\D/g, "");

const isValidEmail = (value: string) =>
  /^[^\s@]+@[^\s@]+\.[^\s@]{2,}$/.test(value.trim());

/** A queue ("fila"); tasks assigned to it reach everyone in it. */
export interface Queue {
  id: string;
  name: string;
}

export interface UserData {
  id?: string;
  name?: string;
  password?: string;
  email?: string;
  phone?: string;
  active?: "ativo" | "desativado";
  /** As the API sends it: ADMIN, SUPERVISOR or COMMMON_USER. */
  role?: string | null;
  departments?: Queue[];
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
  const role     = useSignal<RoleChoice>("USER");
  const queueIds = useSignal<string[]>([]);

  // Only admins hand out roles and queues; the server rejects anyone else anyway
  const canManageAccess = useSignal(false);
  const queues = useSignal<Queue[]>([]);
  const queuesError = useSignal("");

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
      role.value     = toRoleChoice(editingUser.role);
      queueIds.value = (editingUser.departments ?? []).map((q) => q.id);
    } else {
      name.value     = "";
      password.value = "";
      email.value    = "";
      phone.value    = "";
      active.value   = "ativo";
      role.value     = "USER";
      queueIds.value = [];
    }
  });

  // Roles live in the token in browser storage, so this has to run on the client
  // eslint-disable-next-line qwik/no-use-visible-task
  useVisibleTask$(async ({ track }) => {
    track(() => isOpen);
    canManageAccess.value = isAdmin();
    if (!isOpen || !canManageAccess.value || queues.value.length > 0) return;
    try {
      const res = await apiFetch(`${API_URL}/department`);
      if (!res.ok) throw new Error(await readErrorMessage(res, `Erro ${res.status}`));
      const list: Queue[] = await res.json();
      queues.value = list
        .map((q) => ({ id: q.id, name: q.name }))
        .sort((a, b) => a.name.localeCompare(b.name));
      queuesError.value = "";
    } catch (e: any) {
      queuesError.value = "Não foi possível carregar as filas: " + e.message;
    }
  }, { strategy: "document-ready" });

  const toggleQueue = $((id: string) => {
    queueIds.value = queueIds.value.includes(id)
      ? queueIds.value.filter((q) => q !== id)
      : [...queueIds.value, id];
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

      // Perfil e filas só vão quando quem edita é administrador
      if (canManageAccess.value) {
        payload.role = role.value;
        payload.departmentIds = queueIds.value;
      }

      const url    = isEditing ? `${API_URL}/person/${editingUser!.id}` : `${API_URL}/person`;
      const method = isEditing ? "PUT" : "POST";

      const res = await apiFetch(url, {
        method,
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify(payload),
      });

      if (!res.ok) throw new Error(await readErrorMessage(res, `Erro ao salvar: ${res.status}`));

      name.value     = "";
      password.value = "";
      email.value    = "";
      phone.value    = "";
      active.value   = "ativo";
      role.value     = "USER";
      queueIds.value = [];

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

              {canManageAccess.value && (
                <>
                  {/* Perfil */}
                  <div class={styles.fieldGroup}>
                    <label class={styles.fieldLabel} for="user-role">Perfil</label>
                    <div class={styles.selectWrapper}>
                      <select
                        id="user-role"
                        class={styles.selectField}
                        value={role.value}
                        onChange$={(e) => (role.value = (e.target as HTMLSelectElement).value as RoleChoice)}
                        disabled={isSaving.value}
                      >
                        {(Object.keys(ROLE_LABELS) as RoleChoice[]).map((choice) => (
                          <option key={choice} value={choice}>{ROLE_LABELS[choice]}</option>
                        ))}
                      </select>
                    </div>
                  </div>

                  {/* Filas */}
                  <fieldset class={styles.fieldGroup}>
                    <legend class={styles.fieldLabel}>Filas</legend>
                    {queuesError.value ? (
                      <span class={styles.fieldError}>{queuesError.value}</span>
                    ) : (
                      <div class={styles.queueList}>
                        {queues.value.map((queue) => {
                          const selected = queueIds.value.includes(queue.id);
                          return (
                            <label
                              key={queue.id}
                              class={[styles.queueChip, selected ? styles.queueChipSelected : ""]}
                            >
                              <input
                                type="checkbox"
                                class={styles.queueCheckbox}
                                checked={selected}
                                disabled={isSaving.value}
                                onChange$={() => toggleQueue(queue.id)}
                              />
                              {queue.name}
                            </label>
                          );
                        })}
                      </div>
                    )}
                    <span class={styles.fieldHint}>
                      Tarefas atribuídas a uma fila chegam a todos os seus membros.
                    </span>
                  </fieldset>
                </>
              )}

            </div>
          </div>
        </div>
      </div>
    </div>
  );
});