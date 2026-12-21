import { defineConfig } from 'vite';
import react from '@vitejs/plugin-react';

// GitHub Pages serves the site from /DVX-exe/, while Netlify (and local dev)
// serve it from the domain root. A wrong base makes the browser request
// /DVX-exe/assets/*.js on Netlify, the SPA fallback answers with HTML and the
// page stays blank. VITE_BASE can override the value explicitly.
const base =
  process.env.VITE_BASE ||
  (process.env.GITHUB_ACTIONS === 'true' && !process.env.NETLIFY ? '/DVX-exe/' : '/');

export default defineConfig({
  base,
  plugins: [react()],
});
