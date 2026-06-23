/*
 * WHAT IS THIS FILE?
 *
 * Entry point for the Node HTTP server used in production. It wraps the Qwik City
 * SSR handler and serves the pre-built static assets. The app is mounted under the
 * sub-path configured at build time (BASE_PATH, e.g. "/naty/"), so this server
 * already answers on the full prefixed paths and nginx forwards them unchanged.
 *
 * Run with: `node server/entry.node-server`
 * Docs: https://qwik.dev/docs/deployments/node/
 */
import { createQwikCity } from "@builder.io/qwik-city/middleware/node";
import qwikCityPlan from "@qwik-city-plan";
import render from "./entry.ssr";
import { createServer } from "node:http";

// Port the container listens on (mapped to 127.0.0.1:3000 on the host).
const PORT = Number(process.env.PORT ?? 3000);
// Bind to all interfaces inside the container so the published port is reachable.
const HOST = process.env.HOST ?? "0.0.0.0";

const { router, notFound, staticFile } = createQwikCity({
  render,
  qwikCityPlan,
  static: {
    cacheControl: "public, max-age=31536000, immutable",
  },
});

const server = createServer();

server.on("request", (req, res) => {
  staticFile(req, res, () => {
    router(req, res, () => {
      notFound(req, res, () => {});
    });
  });
});

server.listen(PORT, HOST, () => {
  // eslint-disable-next-line no-console
  console.log(`Node SSR server listening on http://${HOST}:${PORT}`);
});
