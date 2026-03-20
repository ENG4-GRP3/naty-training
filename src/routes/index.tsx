import { component$ } from "@builder.io/qwik";
import type { DocumentHead } from "@builder.io/qwik-city";
import styles from "./login.module.css";

export default component$(() => {
  return (
    <div class={styles.page}>
      <img
        class={styles["bg-pattern"]}
        src="src\main\resources\static\images\login-bg.jpeg"
        alt=""
        aria-hidden="true"
      />

      <section class={styles["logo-section"]}>
        <img
          class={styles["logo-img"]}
          src="src\main\resources\static\images\naty-logo-transparent.png"
          alt="Secretária Naty logo"
        />
      </section>

      <aside class={styles["login-panel"]}>
        <h1 class={styles["welcome-title"]}>Seja Bem Vindo!</h1>

        <form class={styles.form} preventdefault:submit>
          <input
            class={styles["input-field"]}
            type="text"
            placeholder="Username"
            name="username"
            autoComplete="username"
          />

          <div class={styles["password-wrapper"]}>
            <input
              class={styles["input-field"]}
              type="password"
              placeholder="Password"
              name="password"
              autoComplete="current-password"
            />
            <button type="button" class={styles["forgot-password"]}>
              Forgot Password
            </button>
          </div>

          <label class={styles["remember-me"]}>
            <input
              class={styles["remember-checkbox"]}
              type="checkbox"
              name="remember"
            />
            <span class={styles["remember-label"]}>Remember me</span>
          </label>

          <button type="submit" class={styles["login-btn"]}>
            LOGIN
          </button>
        </form>
      </aside>
    </div>
  );
});

export const head: DocumentHead = {
  title: "NatyTraining - Login",
  meta: [
    {
      name: "description",
      content: "Login to NatyTraining platform",
    },
  ],
};
