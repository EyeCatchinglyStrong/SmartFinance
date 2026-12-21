import { defineConfig } from '@playwright/test';
const live = process.env.ADMIN_COMPOSE === '1';
export default defineConfig({
 testDir: 'e2e',
 timeout: 60000,
 use: {
  baseURL: live ? 'https://localhost' : 'http://127.0.0.1:4173',
  channel: process.env.CHROME_CHANNEL || 'chrome',
  viewport: {width:1440,height:900},
 },
 webServer: live ? undefined : {
  command:'node e2e/serve.cjs', url:'http://127.0.0.1:4173/admin/'
 }
});
