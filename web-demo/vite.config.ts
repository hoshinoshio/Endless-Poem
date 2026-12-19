import { defineConfig } from 'vite'

export default defineConfig({
  base: './',
  build: {
    target: 'es2022',
    modulePreload: false, chunkSizeWarningLimit: 1100,
    rolldownOptions: { output: { codeSplitting: false } }
  }
})
