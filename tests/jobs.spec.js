const { test, expect } = require('./fixtures');

const count = (app, k) => app.screen('jobs').locator(`[data-act="cfilter"][data-v="${k}"] .num`);

test.describe('Job tracker', () => {
  test.beforeEach(async ({ app }) => { await app.go('jobs'); });

  test('filter counts match the demo data', async ({ app }) => {
    for (const [k, n] of [['all', '8'], ['saved', '2'], ['applied', '4'], ['interview', '2'], ['offer', '0'], ['closed', '1']]) {
      await expect(count(app, k)).toHaveText(n);
    }
    await expect(app.screen('jobs').locator('.cp-job')).toHaveCount(8);
  });

  test('filters show only that stage', async ({ app }) => {
    const s = app.screen('jobs');
    await s.locator('[data-act="cfilter"][data-v="closed"]').click();
    await expect(s.locator('.cp-job')).toHaveCount(1);
    await expect(s.locator('.cp-job')).toContainText('Brightpath');
    await expect(s.locator('[data-act="cfilter"][data-v="closed"]')).toHaveAttribute('aria-pressed', 'true');
    await s.locator('[data-act="cfilter"][data-v="offer"]').click();
    await expect(s).toContainText('Nothing here yet.');
    await s.locator('[data-act="cfilter"][data-v="interview"]').click();
    await expect(s.locator('.cp-job')).toHaveCount(2);
  });

  test('the filter is remembered after a reload', async ({ app }) => {
    await app.screen('jobs').locator('[data-act="cfilter"][data-v="saved"]').click();
    await app.reload();
    await app.go('jobs');
    await expect(app.screen('jobs').locator('.cp-job')).toHaveCount(2);
  });

  test('add a role; company and role are required', async ({ app }) => {
    const s = app.screen('jobs');
    await s.locator('[data-act="waddapp"]').click();
    await app.page.locator('#aaCo').fill('Acme');
    await app.page.locator('#aaSave').click();
    await expect(app.toast).toHaveText('Add the company and the role.');
    await app.page.locator('#aaRole').fill('PM Intern');
    await app.page.locator('#aaSave').click();
    await expect(count(app, 'all')).toHaveText('9');
    await expect(count(app, 'saved')).toHaveText('3');
    await expect(s).toContainText('Acme');
    await app.go('today');
    await expect(app.page.locator('.db-stat').first().locator('b')).toHaveText('9');
  });

  test('move a role to Interview gives it a date', async ({ app }) => {
    const s = app.screen('jobs');
    await s.locator('[data-act="wapp"][data-id="a8"]').click();
    await expect(app.sheet).toContainText('Copperline');
    await app.sheet.locator('[data-st="interview"]').click();
    await expect(app.toast).toContainText('Interview!');
    await expect(count(app, 'interview')).toHaveText('3');
    await app.go('today');
    await expect(app.page.locator('.db-stat').nth(1).locator('b')).toHaveText('3');
  });

  test('move a saved role to Applied asks how long it took', async ({ app }) => {
    await app.screen('jobs').locator('[data-act="wapp"][data-id="a9"]').click();
    await app.sheet.locator('[data-st="applied"]').click();
    await expect(app.sheet).toContainText('How long did it take?');
    await app.page.locator('#tsSkip').click();
    await expect(count(app, 'applied')).toHaveText('5');
    await expect(count(app, 'saved')).toHaveText('1');
  });

  test('closing a role removes it from active and counts it kindly', async ({ app }) => {
    await app.screen('jobs').locator('[data-act="wapp"][data-id="a3"]').click();
    await app.sheet.locator('[data-st="closed"]').click();
    await expect(app.toast).toContainText('It still counts');
    await expect(count(app, 'all')).toHaveText('7');
  });

  test('remove a role', async ({ app }) => {
    await app.screen('jobs').locator('[data-act="cfilter"][data-v="closed"]').click();
    await app.screen('jobs').locator('[data-act="wapp"][data-id="a5"]').click();
    await app.page.locator('#apDel').click();
    await expect(app.toast).toHaveText('Removed.');
    await expect(count(app, 'closed')).toHaveText('0');
  });

  test('each card has the right action button', async ({ app }) => {
    const s = app.screen('jobs');
    await expect(s.locator('[data-act="wfollow"][data-id="a2"]')).toBeVisible(); // overdue follow-up
    await expect(s.locator('[data-act="wbrief"][data-id="a4"]')).toBeVisible(); // interview
    await expect(s.locator('[data-act="wcover"][data-id="a9"]')).toBeVisible(); // saved
  });
});
