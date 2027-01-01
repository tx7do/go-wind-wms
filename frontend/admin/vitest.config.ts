import Vue from '@vitejs/plugin-vue';
import VueJsx from '@vitejs/plugin-vue-jsx';
import { configDefaults, defineConfig } from 'vitest/config';

export default defineConfig({
  plugins: [Vue(), VueJsx()],
  test: {
    environment: 'happy-dom',
    exclude: [...configDefaults.exclude, '**/e2e/**'],
    // Only active when vitest is run with --coverage (CI uploads lcov to Codecov).
    // include keeps the report to hand-written source: without it, coverage.all
    // sweeps dist/, config files and every workspace script into the lcov.
    coverage: {
      provider: 'v8',
      reporter: ['text', 'lcov'],
      reportsDirectory: './coverage',
      include: ['packages/**/src/**', 'apps/*/src/**', 'internal/*/src/**'],
      exclude: [
        ...configDefaults.coverage.exclude,
        '**/__tests__/**',
        '**/*.{test,spec}.?(c|m)[jt]s?(x)',
      ],
    },
  },
});
