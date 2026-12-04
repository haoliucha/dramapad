import { defineConfig } from "astro/config";

export default defineConfig({
	site: "https://dramapad.hidawnllc.com",
	output: "static",
	trailingSlash: "never",
	build: { format: "file", inlineStylesheets: "never" },
	devToolbar: { enabled: false },
	server: { host: "127.0.0.1", port: 4331 },
});
