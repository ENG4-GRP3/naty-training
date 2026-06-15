// Centralized authenticated fetch with transparent JWT refresh.
//
// On a 401 (expired/invalid access token) it calls POST /auth/refresh once with
// the stored refresh token, persists the rotated tokens and replays the original
// request. If the refresh fails the session is cleared and the user is sent to
// the login screen. A 403 (authenticated but forbidden by role) is passed through
// untouched — only authentication failures trigger a refresh.

export const API_URL = "http://localhost:8080";

const ACCESS_KEY = "accessToken";
const REFRESH_KEY = "refreshToken";
const USERNAME_KEY = "username";

interface TokenResponse {
  accessToken: string;
  refreshToken?: string;
  username?: string;
}

const getAccessToken = (): string | null =>
  localStorage.getItem(ACCESS_KEY) ?? sessionStorage.getItem(ACCESS_KEY);

const getRefreshToken = (): string | null =>
  localStorage.getItem(REFRESH_KEY) ?? sessionStorage.getItem(REFRESH_KEY);

/** Persists tokens into whichever storage the session already lives in (sessionStorage by default). */
const storeTokens = (tokens: TokenResponse) => {
  const storage = localStorage.getItem(ACCESS_KEY) ? localStorage : sessionStorage;
  storage.setItem(ACCESS_KEY, tokens.accessToken);
  if (tokens.refreshToken) storage.setItem(REFRESH_KEY, tokens.refreshToken);
  if (tokens.username) storage.setItem(USERNAME_KEY, tokens.username);
  document.cookie = `accessToken=${tokens.accessToken}; path=/; SameSite=Strict`;
};

/** Clears every trace of the session from both storages and the cookie. */
export const clearSession = () => {
  [localStorage, sessionStorage].forEach((s) => {
    s.removeItem(ACCESS_KEY);
    s.removeItem(REFRESH_KEY);
    s.removeItem(USERNAME_KEY);
  });
  document.cookie = "accessToken=; path=/; Max-Age=0; SameSite=Strict";
};

const redirectToLogin = () => {
  clearSession();
  if (typeof window !== "undefined") window.location.href = "/";
};

// Single-flight guard: concurrent 401s share one refresh round-trip instead of
// each firing their own (and racing to overwrite the stored tokens).
let refreshInFlight: Promise<string | null> | null = null;

const refreshAccessToken = (): Promise<string | null> => {
  if (refreshInFlight) return refreshInFlight;

  const refreshToken = getRefreshToken();
  if (!refreshToken) return Promise.resolve(null);

  refreshInFlight = (async () => {
    try {
      const res = await fetch(`${API_URL}/auth/refresh`, {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ refreshToken }),
      });
      if (!res.ok) return null;
      const tokens = (await res.json()) as TokenResponse;
      storeTokens(tokens);
      return tokens.accessToken;
    } catch {
      return null;
    } finally {
      refreshInFlight = null;
    }
  })();

  return refreshInFlight;
};

/**
 * Authenticated fetch. Attaches the bearer token, and on a 401 refreshes the
 * token once and retries. Accepts a path (e.g. "/task") or an absolute URL.
 * The returned Response behaves exactly like the native `fetch` result.
 */
export const apiFetch = async (input: string, init: RequestInit = {}): Promise<Response> => {
  const url = input.startsWith("http") ? input : `${API_URL}${input}`;

  const withAuth = (token: string | null): RequestInit => ({
    ...init,
    headers: {
      ...(init.headers as Record<string, string> | undefined),
      ...(token ? { Authorization: `Bearer ${token}` } : {}),
    },
  });

  let res = await fetch(url, withAuth(getAccessToken()));
  if (res.status !== 401) return res;

  // Access token rejected — try to refresh once, then replay the request.
  const newToken = await refreshAccessToken();
  if (!newToken) {
    redirectToLogin();
    return res;
  }

  res = await fetch(url, withAuth(newToken));
  if (res.status === 401) redirectToLogin();
  return res;
};
