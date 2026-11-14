const { test, expect } = require('./fixtures');

const TABS = [
  ['today', 'Dashboard'],
  ['profile', 'Career profile'],
  ['resume', 'Resume & cover letters'],
  ['interview', 'Interview prep'],
  ['jobs', 'Job tracker'],
];

test.describe('Navigation', () => {
  test('shows exactly the five career tabs', async ({ app }) => {
    await expect(app.page.locator('.tab')).toHaveCount(5);
    const names = await app.page.locator('.tab').evaluateAll(els => els.map(e => e.dataset.tab));
    expect(names).toEqual(TABS.map(t => t[0]));
  });

  test('opens on the Dashboard', async ({ app }) => {
    await expect(app.screen('today')).toBeVisible();
    await expect(app.tab('today')).toHaveAttribute('aria-current', 'page');
    await expect(app.page).toHaveTitle(/Career Pilot/);
  });

  for (const [name, title] of TABS) {
    test(`${title} tab shows only its own screen and marks the tab current`, async ({ app }) => {
      await app.go(name);
      await expect(app.page.locator('#topTitle')).toHaveText(title);
      await expect(app.tab(name)).toHaveAttribute('aria-current', 'page');
      await expect(app.page.locator('.tab[aria-current="page"]')).toHaveCount(1);
      await expect(app.page.locator('.screen:not([hidden])')).toHaveCount(1);
      await expect(app.screen(name)).not.toBeEmpty();
    });
  }

  test('older life modules are not reachable from the navigation', async ({ app }) => {
    for (const old of ['health', 'money', 'mind', 'friends', 'partner', 'plan', 'areas']) {
      await expect(app.page.locator(`.tab[data-tab="${old}"]`)).toHaveCount(0);
    }
  });

  test('desktop: brand, Demo tour and Reset are in the sidebar', async ({ app }, info) => {
    test.skip(info.project.name !== 'desktop', 'desktop only');
    await expect(app.page.locator('.side .brand')).toContainText('Career Pilot');
    await expect(app.page.locator('#tourBtn')).toBeVisible();
    await expect(app.page.locator('#resetBtn')).toBeVisible();
    await expect(app.page.locator('.db-foot')).toBeHidden();
  });

  test('phone: Demo tour and Reset are at the bottom of the Dashboard', async ({ app }, info) => {
    test.skip(info.project.name !== 'phone', 'phone only');
    await expect(app.page.locator('#tourBtn')).toBeHidden();
    await expect(app.page.locator('[data-act="demotour"]')).toBeVisible();
    await expect(app.page.locator('[data-act="demoreset"]')).toBeVisible();
    await app.page.locator('[data-act="demotour"]').click();
    await expect(app.sheet).toContainText('Demo tour');
  });
});

test.describe('Layout', () => {
  test('desktop: sidebar on the left, full height', async ({ app }, info) => {
    test.skip(info.project.name !== 'desktop', 'desktop only');
    const box = await app.page.locator('.side').boundingBox();
    expect(box.x).toBe(0);
    expect(box.width).toBeLessThan(320);
    expect(box.height).toBeGreaterThan(800);
    const main = await app.page.locator('.main').boundingBox();
    expect(main.x).toBeGreaterThanOrEqual(box.width - 1);
  });

  test('phone: tabs become a bottom bar', async ({ app }, info) => {
    test.skip(info.project.name !== 'phone', 'phone only');
    const tabs = await app.page.locator('nav.tabs').boundingBox();
    const vh = await app.page.evaluate(() => window.innerHeight);
    expect(tabs.y + tabs.height).toBeGreaterThan(vh - 12); // sits on the bottom edge (inside the bar's padding)
    expect(tabs.height).toBeLessThan(100);
    for (const [name] of TABS) await expect(app.tab(name)).toBeVisible();
  });

  for (const [name] of TABS) {
    test(`no sideways scrolling on ${name}`, async ({ app }) => {
      await app.go(name);
      const overflow = await app.page.evaluate(() => document.documentElement.scrollWidth - window.innerWidth);
      expect(overflow).toBeLessThanOrEqual(0);
    });
  }

  test('dashboard hides the chat dock; other tabs show it', async ({ app }) => {
    await expect(app.page.locator('#voiceForm')).toBeHidden();
    await app.go('jobs');
    await expect(app.page.locator('#voiceForm')).toBeVisible();
  });
});
