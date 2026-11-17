/* global save */ // the app's own save(), called inside the page
const { test, expect } = require('./fixtures');

test.describe('Saving, reset and old data', () => {
  test('changes survive a reload', async ({ app }) => {
    await app.go('interview');
    await app.screen('interview').locator('[data-act="cpractice"][data-id="q2"]').click();
    await app.page.locator('[data-rate="strong"]').click();
    await app.reload();
    await app.go('interview');
    await expect(app.screen('interview')).toContainText('1/7');
  });

  test('Reset the demo restores the demo data', async ({ app }) => {
    await app.go('jobs');
    await app.screen('jobs').locator('[data-act="cfilter"][data-v="closed"]').click();
    await app.screen('jobs').locator('[data-act="wapp"][data-id="a5"]').click();
    await app.page.locator('#apDel').click();
    await app.reset();
    await expect(app.toast).toHaveText('Demo reset.');
    await expect(app.screen('today')).toBeVisible();
    await expect(app.page.locator('.db-stat').first().locator('b')).toHaveText('8');
    const st = await app.state();
    expect(st.work.apps).toHaveLength(9);
  });

  test('older saved data without career info still loads', async ({ app }) => {
    await app.page.evaluate(() => {
      save(); // nothing is saved until the first change
      const s = JSON.parse(localStorage.getItem('aa-proto'));
      delete s.career;
      localStorage.setItem('aa-proto', JSON.stringify(s));
    });
    await app.reload();
    await expect(app.page.locator('.db-hello h1')).toHaveText('Good morning, Olivia');
    for (const t of ['profile', 'resume', 'interview', 'jobs']) await app.go(t);
  });

  test('a profile saved without a name falls back to Olivia', async ({ app }) => {
    await app.page.evaluate(() => {
      save();
      const s = JSON.parse(localStorage.getItem('aa-proto'));
      delete s.career.profile.name;
      localStorage.setItem('aa-proto', JSON.stringify(s));
    });
    await app.reload();
    await expect(app.page.locator('.db-hello h1')).toHaveText('Good morning, Olivia');
  });

  test('broken saved data falls back to the demo', async ({ app }) => {
    await app.page.evaluate(() => localStorage.setItem('aa-proto', '{not json'));
    await app.reload();
    await expect(app.page.locator('.db-stat').first().locator('b')).toHaveText('8');
  });
});

test.describe('Sheets, tour and theme', () => {
  test('Escape and clicking outside close a sheet', async ({ app }) => {
    await app.tour();
    await expect(app.scrim).toHaveClass(/on/);
    await app.page.keyboard.press('Escape');
    await expect(app.scrim).not.toHaveClass(/on/);
    await app.tour();
    await app.scrim.click({ position: { x: 5, y: 5 } });
    await expect(app.scrim).not.toHaveClass(/on/);
  });

  test('demo tour describes the career tabs', async ({ app }) => {
    await app.tour();
    await expect(app.sheet).toContainText('Demo tour');
    await expect(app.sheet.locator('li')).toHaveCount(7);
    await expect(app.sheet).toContainText('AI career assistant');
    await app.page.locator('#tourOk').click();
    await expect(app.scrim).not.toHaveClass(/on/);
  });

  test('sheets open as a dialog with focus inside', async ({ app }) => {
    await app.tour();
    await expect(app.sheet).toHaveAttribute('role', 'dialog');
    const inside = await app.page.evaluate(() => document.getElementById('sheet').contains(document.activeElement));
    expect(inside).toBe(true);
  });

  test('theme choice applies and survives a demo reset', async ({ app }) => {
    await app.page.locator('#themeBtn').click();
    await app.page.locator('[data-theme-id="dark"]').click();
    await expect(app.page.locator('html')).toHaveAttribute('data-theme', 'dark');
    await app.page.locator('#thDone').click();
    await expect(app.scrim).not.toHaveClass(/on/); // let the sheet close before pressing Reset
    await app.reset();
    await expect(app.toast).toHaveText('Demo reset.');
    await app.reload();
    await expect(app.page.locator('html')).toHaveAttribute('data-theme', 'dark');
  });

  for (const theme of ['light', 'dark', 'sage', 'sand', 'ocean', 'plum']) {
    test(`every tab renders in the ${theme} theme`, async ({ app }) => {
      await app.page.evaluate(t => localStorage.setItem('aa-theme', t), theme);
      await app.reload();
      for (const t of ['today', 'profile', 'resume', 'interview', 'jobs']) await app.go(t);
      const bg = await app.page.evaluate(() => getComputedStyle(document.body).backgroundColor);
      expect(bg).not.toBe('rgba(0, 0, 0, 0)');
    });
  }
});
