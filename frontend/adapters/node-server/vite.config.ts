import { nodeServerAdapter } from "@builder.io/qwik-city/adapters/node-server/vite";
import { extendConfig } from "@builder.io/qwik-city/vite";
import baseConfig from "../../vite.config";

/**
 * Production server build. Extends the base vite config (which reads the BASE_PATH
 * env var for the deploy sub-path) and emits the Node SSR bundle to `server/`.
 */
export default extendConfig(baseConfig, () => {
  return {
    build: {
      ssr: true,
      rollupOptions: {
        input: ["src/entry.node-server.tsx", "@qwik-city-plan"],
      },
    },
    plugins: [nodeServerAdapter({ name: "node-server" })],
  };
});
