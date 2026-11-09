// The signed-in user's roles, read from the access token's `roles` claim.
//
// This only decides what the UI shows. The server is the gate: every role check is
// repeated there, and a forbidden action comes back as a 403 regardless.

import { getAccessToken } from "./api";

/** The roles a person can be given in the user form. */
export type RoleChoice = "ADMIN" | "SUPERVISOR" | "USER";

export const ROLE_LABELS: Record<RoleChoice, string> = {
  ADMIN: "Administrador",
  SUPERVISOR: "Supervisor",
  USER: "Usuário",
};

// V4 seeded the common user as COMMMON_USER (sic); accept the fixed spelling too
const COMMON_USER_SPELLINGS = ["COMMMON_USER", "COMMON_USER", "USER"];

const decodePayload = (token: string): Record<string, unknown> | null => {
  const part = token.split(".")[1];
  if (!part) return null;
  const base64 = part.replace(/-/g, "+").replace(/_/g, "/");
  const padded = base64.padEnd(Math.ceil(base64.length / 4) * 4, "=");
  try {
    const bytes = Uint8Array.from(atob(padded), (c) => c.charCodeAt(0));
    return JSON.parse(new TextDecoder().decode(bytes));
  } catch {
    return null;
  }
};

/** The roles in the stored access token; empty on the server or when signed out. */
export const getRoles = (): string[] => {
  if (typeof window === "undefined") return [];
  const token = getAccessToken();
  if (!token) return [];
  const roles = decodePayload(token)?.roles;
  return Array.isArray(roles) ? roles.map(String) : [];
};

export const isAdmin = (roles: string[] = getRoles()): boolean => roles.includes("ADMIN");

export const isCommonUser = (role?: string | null): boolean =>
  !!role && COMMON_USER_SPELLINGS.includes(role.trim().toUpperCase());

/** The form choice for a role as the API sends it (`COMMMON_USER` becomes `USER`). */
export const toRoleChoice = (role?: string | null): RoleChoice => {
  const normalized = role?.trim().toUpperCase();
  if (normalized === "ADMIN") return "ADMIN";
  if (normalized === "SUPERVISOR") return "SUPERVISOR";
  return "USER";
};

export const roleLabel = (role?: string | null): string =>
  role ? ROLE_LABELS[toRoleChoice(role)] : "—";
