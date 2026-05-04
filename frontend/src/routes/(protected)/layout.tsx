import { component$, Slot } from "@builder.io/qwik";
import { type RequestHandler } from "@builder.io/qwik-city";

// Guard SSR — roda no servidor antes de renderizar
export const onRequest: RequestHandler = async ({ url, redirect, cookie }) => {
  const token = cookie.get("accessToken")?.value;

  if (!token) {
    throw redirect(302, "/");
  }
};

// Layout transparente — só renderiza o conteúdo da rota
export default component$(() => {
  return <Slot />;
});