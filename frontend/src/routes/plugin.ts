import { type RequestHandler } from "@builder.io/qwik-city";

// Rotas que não precisam de autenticação
const PUBLIC_ROUTES = ["/", "/auth/callback"];

export const onRequest: RequestHandler = async ({ url, redirect, cookie }) => {
  const isPublic = PUBLIC_ROUTES.some((route) => url.pathname === route);
  
  if (isPublic) return;

  // Verifica se tem token nos cookies (SSR-safe)
  const token = cookie.get("accessToken")?.value;

  if (!token) {
    throw redirect(302, "/");
  }
};