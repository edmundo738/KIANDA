import { defineConfig } from 'vite';

export default defineConfig({
  server: {
    host: '0.0.0.0',
    allowedHosts: ['.e2b.app'],
    proxy: {
      '/multiplayer': {
        target: 'ws://127.0.0.1:3001',
        ws: true,
      },
    },
  },
});
