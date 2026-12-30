import { defineConfig } from 'vitest/config';

// `base: './'` keeps every path relative, so one build runs from a folder, from GitHub Pages and inside a phone wrapper.
export default defineConfig({
  base: './',
  build: { target: 'es2022', chunkSizeWarningLimit: 1800, assetsInlineLimit: 0 },
  server: { host: '127.0.0.1' },
  test: { include: ['tests/**/*.test.ts'] },
});
