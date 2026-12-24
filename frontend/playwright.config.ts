import { defineConfig, devices } from '@playwright/test';

export default defineConfig({
    testDir: 'tests',
    testMatch: '*.spec.ts',
    fullyParallel: true,
    forbidOnly: true,
    use: { baseURL: 'http://localhost:4173' },
    projects: [{ name: 'chromium', use: devices['Desktop Chrome'] }],
    webServer: { command: 'node tests/server.ts', url: 'http://localhost:4173' },
});
