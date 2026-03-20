import { component$ } from "@builder.io/qwik";
import type { DocumentHead } from "@builder.io/qwik-city";
import { LoginForm } from "~/components/auth/login-form";

export default component$(() => {
  return <LoginForm />;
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
