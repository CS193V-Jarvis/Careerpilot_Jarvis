// Shared setup: every test opens a fresh copy of the prototype (empty localStorage)
// and fails if the page throws a JavaScript error or logs a console error.
const path = require('path');
const { test: base, expect } = require('@playwright/test');

const APP_URL = 'file://' + path.resolve(__dirname, '..', 'jarvis-prototype.html');

const test = base.extend({
  app: async ({ page }, use) => {
    const errors = [];
    page.on('pageerror', e => errors.push(e.message));
    page.on('console', m => { if (m.type() === 'error') errors.push(m.text()); });
    await page.goto(APP_URL);
    const app = {
      page,
      errors,
      tab: name => page.locator(`.tab[data-tab="${name}"]`),
      go: async name => { await page.locator(`.tab[data-tab="${name}"]`).click(); await expect(page.locator(`#s-${name}`)).toBeVisible(); },
      screen: name => page.locator(`#s-${name}`),
      sheet: page.locator('#sheet'),
      scrim: page.locator('#scrim'),
      toast: page.locator('#toast'),
      state: () => page.evaluate(() => JSON.parse(localStorage.getItem('aa-proto') || 'null')),
      reload: async () => { await page.reload(); },
      // Demo tour and Reset live in the sidebar on desktop and at the bottom of the Dashboard on phones
      tour: async () => { if (await page.locator('#tourBtn').isVisible()) return page.locator('#tourBtn').click(); await app.go('today'); await page.locator('[data-act="demotour"]').click(); },
      reset: async () => { if (await page.locator('#resetBtn').isVisible()) return page.locator('#resetBtn').click(); await app.go('today'); await page.locator('[data-act="demoreset"]').click(); },
    };
    await use(app);
    expect(errors, 'JavaScript errors on the page').toEqual([]);
  },
});

module.exports = { test, expect, APP_URL };
