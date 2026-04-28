import { component$, useSignal } from "@builder.io/qwik";
import { useNavigate } from "@builder.io/qwik-city";
import styles from "./login-form.module.css";

const API_URL = "http://localhost:8080";

export const LoginForm = component$(() => {
  const username = useSignal("");
  const password = useSignal("");
  const remember = useSignal(false);
  const isLoading = useSignal(false);
  const errorMsg = useSignal("");
  const nav = useNavigate();

  return (
    <div class={styles.page}>
      <img
        class={styles["bg-pattern"]}
        src="/images/login-bg.jpeg"
        alt=""
        aria-hidden="true"
      />

      <section class={styles["logo-section"]}>
        <img
          class={styles["logo-img"]}
          src="/images/naty-logo-transparent.png"
          alt="Secretária Naty logo"
        />
      </section>

      <aside class={styles["login-panel"]}>
        <h1 class={styles["welcome-title"]}>Seja Bem Vindo!</h1>

        <form
          class={styles.form}
          preventdefault:submit
          onSubmit$={async () => {
            errorMsg.value = "";

            if (!username.value.trim() || !password.value.trim()) {
              errorMsg.value = "Preencha usuário e senha.";
              return;
            }

            isLoading.value = true;

            try {
              const response = await fetch(`${API_URL}/auth/signin`, {
                method: "POST",
                headers: { "Content-Type": "application/json" },
                body: JSON.stringify({
                  username: username.value.trim(),
                  password: password.value,
                }),
              });

              if (!response.ok) {
                errorMsg.value = "Usuário ou senha inválidos.";
                return;
              }

              const token = await response.json();

              // Salva token — localStorage se "lembrar-me", senão sessionStorage
              const storage = remember.value ? localStorage : sessionStorage;
              storage.setItem("accessToken", token.accessToken);
              storage.setItem("refreshToken", token.refreshToken ?? "");
              storage.setItem("username", token.username ?? "");

              await nav("/dashboard");
            } catch {
              errorMsg.value = "Erro ao conectar com o servidor.";
            } finally {
              isLoading.value = false;
            }
          }}
        >
          <input
            class={styles["input-field"]}
            type="text"
            placeholder="Usuário"
            name="username"
            autoComplete="username"
            value={username.value}
            onInput$={(e) => (username.value = (e.target as HTMLInputElement).value)}
            disabled={isLoading.value}
          />

          <div class={styles["password-wrapper"]}>
            <input
              class={styles["input-field"]}
              type="password"
              placeholder="Senha"
              name="password"
              autoComplete="current-password"
              value={password.value}
              onInput$={(e) => (password.value = (e.target as HTMLInputElement).value)}
              disabled={isLoading.value}
            />
            <button type="button" class={styles["forgot-password"]}>
              Esqueci a Senha
            </button>
          </div>

          <label class={styles["remember-me"]}>
            <input
              class={styles["remember-checkbox"]}
              type="checkbox"
              name="remember"
              checked={remember.value}
              onChange$={(e) => (remember.value = (e.target as HTMLInputElement).checked)}
            />
            <span class={styles["remember-label"]}>Lembrar-me</span>
          </label>

          {errorMsg.value && (
            <p class={styles["errorMsg"]} role="alert">
              {errorMsg.value}
            </p>
          )}

          <button
            type="submit"
            class={styles["login-btn"]}
            disabled={isLoading.value}
          >
            {isLoading.value ? (
              <span style={{ display: "flex", alignItems: "center", gap: "8px", justifyContent: "center" }}>
                <svg
                  width="18"
                  height="18"
                  viewBox="0 0 24 24"
                  fill="none"
                  stroke="currentColor"
                  stroke-width="2.5"
                  stroke-linecap="round"
                  style={{ animation: "spin 0.8s linear infinite" }}
                >
                  <path d="M12 2a10 10 0 0 1 10 10" />
                </svg>
               
              </span>
            ) : (
              "LOGIN"
            )}
          </button>
        </form>
      </aside>
    </div>
  );
});