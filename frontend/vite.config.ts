import react from '@vitejs/plugin-react';
import { defineConfig } from 'vite';

// Built twice: the browser's files into dist/, then the script that writes the pages into .prerender/.
export default defineConfig(({ isSsrBuild }) => ({
    plugins: [react()],
    build: isSsrBuild
        ? { outDir: '.prerender', copyPublicDir: false }
        : {
            outDir: 'dist',
            manifest: true,
            modulePreload: { polyfill: false },
            rollupOptions: { input: 'src/client.tsx' },
        },
}));
