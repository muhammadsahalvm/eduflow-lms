import path from "node:path"
import { fileURLToPath } from "node:url"
import { defineConfig } from "vite"
import react from "@vitejs/plugin-react"
import tailwindcss from "@tailwindcss/vite"
import { VitePWA } from "vite-plugin-pwa"

const __dirname = path.dirname(fileURLToPath(import.meta.url))

export default defineConfig({
  plugins: [
    react(),
    tailwindcss(),
    VitePWA({
      registerType: "autoUpdate",
      includeAssets: ["favicon.png", "brand.png"],
      manifest: {
        name: "EduFlow LMS",
        short_name: "EduFlow",
        description: "EduFlow LMS, the workspace for admins, mentors and students.",
        theme_color: "#d8105a",
        background_color: "#f7f5f8",
        display: "standalone",
        orientation: "portrait-primary",
        start_url: "/",
        icons: [
          { src: "/pwa-192.png", sizes: "192x192", type: "image/png" },
          { src: "/pwa-512.png", sizes: "512x512", type: "image/png" },
          {
            src: "/pwa-512.png",
            sizes: "512x512",
            type: "image/png",
            purpose: "maskable",
          },
        ],
      },
      workbox: {
        globPatterns: ["**/*.{js,css,html,ico,svg,png,woff2}"],
        // The Flutter web build lives at /mobile/ on the same origin. Without
        // this denylist the React service worker serves the React shell there.
        navigateFallbackDenylist: [/^\/api\//, /^\/uploads\//, /^\/mobile\//],
        runtimeCaching: [
          {
            // Do not cache API responses. They are authenticated and
            // user-specific; a shared device could otherwise show one user's
            // data to the next user from the service-worker cache.
            urlPattern: ({ url }) => url.pathname.startsWith("/uploads/"),
            handler: "CacheFirst",
            options: {
              cacheName: "uploads-cache",
              expiration: { maxEntries: 200, maxAgeSeconds: 604800 },
              cacheableResponse: { statuses: [0, 200] },
            },
          },
        ],
      },
    }),
  ],
  resolve: {
    alias: {
      "@": path.resolve(__dirname, "./src"),
    },
  },
  server: {
    port: 5173,
    strictPort: false,
    // Only used when VITE_API_URL is set to "/api" for same-origin local dev.
    proxy: {
      "/api": {
        target: process.env.VITE_API_URL_PROXY_TARGET ?? "http://localhost:5000",
        changeOrigin: true,
      },
      "/uploads": {
        target: process.env.VITE_API_URL_PROXY_TARGET ?? "http://localhost:5000",
        changeOrigin: true,
      },
    },
  },
})
