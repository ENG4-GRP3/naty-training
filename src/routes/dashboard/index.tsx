import { component$ } from "@builder.io/qwik";
import type { DocumentHead } from "@builder.io/qwik-city";
import { Navbar } from "~/components/navbar/navbar";

export default component$(() => {
  return (
    <div style="display:flex;min-height:100vh;background:#0d1421;">
      <Navbar />
      <main style="margin-left:300px;flex:1;padding:40px;color:#fff;font-family:Poppins,sans-serif;">
        <h1>Dashboard</h1>
      </main>
    </div>
  );
});

export const head: DocumentHead = {
  title: "NatyTraining - Dashboard",
};
