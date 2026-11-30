import { component$, useSignal, useVisibleTask$ } from "@builder.io/qwik";
import { useNavigate } from "@builder.io/qwik-city";
import styles from "./login-form.module.css";
import { API_URL } from "../../utils/api";
import { withBase } from "../../utils/base-path";

type GoogleCredentialResponse = {
  credential: string;
};

type GoogleIdentityApi = {
  initialize: (options: {
    client_id: string;
    callback: (response: GoogleCredentialResponse) => void;
  }) => void;
  renderButton: (
    parent: HTMLElement,
    options: {
      theme: "outline";
      size: "large";
      type: "standard";
      text: "continue_with";
      width: number;
    },
  ) => void;
};

declare global {
  interface Window {
    google?: {
      accounts: {
        id: GoogleIdentityApi;
      };
    };
  }
}

type TokenResponse = {
  accessToken: string;
  refreshToken?: string;
  username?: string;
};

const GOOGLE_SCRIPT_ID = "google-identity-services";
const GOOGLE_CLIENT_ID = import.meta.env.PUBLIC_GOOGLE_CLIENT_ID as
  | string
  | undefined;

const storeSession = (token: TokenResponse) => {
  sessionStorage.setItem("accessToken", token.accessToken);
  sessionStorage.setItem("refreshToken", token.refreshToken ?? "");
  sessionStorage.setItem("username", token.username ?? "");
  document.cookie = `accessToken=${token.accessToken}; path=/; SameSite=Strict`;
};

const loadGoogleIdentity = () =>
  new Promise<void>((resolve, reject) => {
    if (window.google?.accounts.id) {
      resolve();
      return;
    }

    const existingScript = document.getElementById(
      GOOGLE_SCRIPT_ID,
    ) as HTMLScriptElement | null;
    const script = existingScript ?? document.createElement("script");
    script.addEventListener(
      "load",
      () => {
        script.dataset.loaded = "true";
        resolve();
      },
      { once: true },
    );
    script.addEventListener(
      "error",
      () => reject(new Error("Google Identity Services failed to load")),
      { once: true },
    );

    if (!existingScript) {
      script.id = GOOGLE_SCRIPT_ID;
      script.src = "https://accounts.google.com/gsi/client";
      script.async = true;
      script.defer = true;
      document.head.appendChild(script);
    } else if (existingScript.dataset.loaded === "true") {
      reject(new Error("Google Identity Services is unavailable"));
    }
  });

export const LoginForm = component$(() => {
  const username = useSignal("");
  const password = useSignal("");
  const isLoading = useSignal(false);
  const errorMsg = useSignal("");
  const googleButton = useSignal<HTMLDivElement>();
  const nav = useNavigate();

  useVisibleTask$(async () => {
    if (!GOOGLE_CLIENT_ID || !googleButton.value) return;

    try {
      await loadGoogleIdentity();
      const googleIdentity = window.google?.accounts.id;
      if (!googleIdentity || !googleButton.value) {
        throw new Error("Google Identity Services is unavailable");
      }

      googleIdentity.initialize({
        client_id: GOOGLE_CLIENT_ID,
        callback: async ({ credential }) => {
          errorMsg.value = "";
          isLoading.value = true;

          try {
            const response = await fetch(`${API_URL}/auth/google`, {
              method: "POST",
              headers: { "Content-Type": "application/json" },
              body: JSON.stringify({ credential }),
            });

            if (!response.ok) {
              errorMsg.value =
                response.status === 403
                  ? "Não foi possível criar ou acessar sua conta Google."
                  : "Não foi possível autenticar com o Google.";
              return;
            }

            const token = (await response.json()) as TokenResponse;
            storeSession(token);
            await nav(withBase("/dashboard"));
          } catch {
            errorMsg.value = "Erro ao conectar com o servidor.";
          } finally {
            isLoading.value = false;
          }
        },
      });

      googleIdentity.renderButton(googleButton.value, {
        theme: "outline",
        size: "large",
        type: "standard",
        text: "continue_with",
        width: Math.floor(Math.min(400, googleButton.value.clientWidth)),
      });
    } catch {
      errorMsg.value = "Não foi possível carregar o login do Google.";
    }
  });

  return (
    <div class={styles.page}>
      <img
        class={styles["bg-pattern"]}
        src={withBase("/images/login-bg.jpeg")}
        alt=""
        aria-hidden="true"
      />

      <section class={styles["logo-section"]}>
        <img
          class={styles["logo-img"]}
          src={withBase("/images/naty-logo-transparent.png")}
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

              const token = (await response.json()) as TokenResponse;

              // Salva token | Sem opção de "Lembrar-me"
              storeSession(token);
              await nav(withBase("/dashboard"));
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
          </div>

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
                  class={styles["spinner"]}
                >
                  <path d="M12 2a10 10 0 0 1 10 10" />
                </svg>
               
              </span>
            ) : (
              "Entrar"
            )}
          </button>
        </form>

        {GOOGLE_CLIENT_ID && (
          <>
            <div class={styles.separator} aria-hidden="true">
              ou
            </div>
            <div
              ref={googleButton}
              class={styles["google-login"]}
              aria-disabled={isLoading.value}
            />
          </>
        )}
      </aside>
    </div>
  );
});