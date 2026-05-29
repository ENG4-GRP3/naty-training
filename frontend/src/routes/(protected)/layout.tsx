import { component$, Slot, useSignal, useContextProvider } from "@builder.io/qwik";
import { type RequestHandler, useLocation } from "@builder.io/qwik-city";
import { Navbar } from "~/components/navbar/navbar"; // Ajuste este caminho
import { NavbarContext } from "~/context/navbar-context"; // Importe o contexto criado

export const onRequest: RequestHandler = async ({ url, redirect, cookie }) => {
  const token = cookie.get("accessToken")?.value;
  
  // Se NÃO tem token e NÃO está na página de login, redireciona para login.
  if (!token && url.pathname !== "/") {
    throw redirect(302, "/");
  }
};

export default component$(() => {
  const location = useLocation();
  
  // 1. Inicia minimizada (true)
  const isNavbarCollapsed = useSignal(true);

  // 2. Disponibiliza esse estado para qualquer página dentro do <Slot />
  useContextProvider(NavbarContext, isNavbarCollapsed);

  // 3. Verifica se a rota atual é a de Login (ajuste se for /login em vez de /)
  const isLoginPage = location.url.pathname === "/";

  return (
    <>
      {/* Se NÃO for a página de login, renderiza a Navbar */}
      {!isLoginPage && (
        <Navbar
          isCollapsed={isNavbarCollapsed.value}
          onToggle$={() => (isNavbarCollapsed.value = !isNavbarCollapsed.value)}
        />
      )}
      
      {/* O Slot é onde suas páginas (Login, Dashboard, Tarefas) serão injetadas */}
      <Slot />
    </>
  );
});