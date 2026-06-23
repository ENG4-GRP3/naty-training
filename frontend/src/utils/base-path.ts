/**
 * Prefix an app-relative path with the deploy base path so internal links and
 * asset URLs work both in local dev (base "/") and when the app is mounted under
 * a sub-path (e.g. "/naty/" in production).
 *
 * Qwik does NOT automatically prepend the base path to raw `<a href>` values,
 * `nav()` targets, server `redirect()` targets, or `<img src>` — only to the
 * hashed build assets it emits. So any hand-written absolute path ("/dashboard",
 * "/images/logo.png") must be wrapped with this helper.
 *
 * `import.meta.env.BASE_URL` is "/" in dev and "/naty/" in production (it always
 * ends with a slash), so:
 *   withBase("/dashboard")      -> "/naty/dashboard"
 *   withBase("images/logo.png") -> "/naty/images/logo.png"
 */
export const withBase = (path: string): string =>
  `${import.meta.env.BASE_URL}${path.replace(/^\//, "")}`;
