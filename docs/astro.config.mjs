import { defineConfig } from "astro/config";
import zueDocs from "zuedocs/astro";

export default defineConfig({
  site: "https://boat-menubar.ashray.xyz",
  output: "static",
  integrations: [zueDocs()]
});
