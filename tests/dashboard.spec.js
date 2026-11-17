const { test, expect } = require('./fixtures');

test.describe('Dashboard', () => {
  test('greets Olivia with the sketch heading and subtitle', async ({ app }) => {
    const s = app.screen('today');
    await expect(s.locator('.db-hello h1')).toHaveText('Good morning, Olivia');
    await expect(s.locator('.db-hello p')).toHaveText('Here’s where you stand in your career journey today.');
  });

  test('stat cards show 8 applications, 2 interviews, 3 goals', async ({ app }) => {
    const stats = app.screen('today').locator('.db-stat');
    await expect(stats).toHaveCount(3);
    await expect(stats.nth(0)).toContainText('Active applications');
    await expect(stats.nth(0).locator('b')).toHaveText('8');
    await expect(stats.nth(0)).toContainText(/\d+ sent this week/);
    await expect(stats.nth(1)).toContainText('Upcoming interviews');
    await expect(stats.nth(1).locator('b')).toHaveText('2');
    await expect(stats.nth(1)).toContainText('Next: Orbit Learning');
    await expect(stats.nth(2)).toContainText('Career goals in progress');
    await expect(stats.nth(2).locator('b')).toHaveText('3');
  });

  for (const [i, target] of [[0, 'jobs'], [1, 'interview'], [2, 'profile']]) {
    test(`stat card ${i + 1} opens ${target}`, async ({ app }) => {
      await app.screen('today').locator('.db-stat').nth(i).click();
      await expect(app.screen(target)).toBeVisible();
      await expect(app.tab(target)).toHaveAttribute('aria-current', 'page');
    });
  }

  test('AI assistant: empty question does nothing', async ({ app }) => {
    await app.page.locator('#aiForm button[type="submit"]').click();
    await expect(app.screen('today')).toBeVisible();
    await expect(app.page.locator('#aiInput')).toBeFocused();
  });

  test('AI assistant: typed question opens chat and gets an answer', async ({ app }) => {
    await expect(app.page.locator('#aiInput')).toHaveAttribute('placeholder', 'What can I help you with?');
    await app.page.locator('#aiInput').fill('What are my top 3 today?');
    await app.page.locator('#aiInput').press('Enter');
    const chat = app.page.locator('#chat');
    await expect(app.screen('talk')).toBeVisible();
    await expect(chat.locator('.msg.me').last()).toHaveText('What are my top 3 today?');
    await expect(chat.locator('.msg.bot').last()).toContainText('Today’s top 3: Edit the Lumen Labs cover letter');
  });

  test('AI assistant: suggestion chip asks that question', async ({ app }) => {
    await app.screen('today').locator('[data-act="cask"]').first().click();
    const chat = app.page.locator('#chat');
    await expect(chat.locator('.msg.me').last()).toHaveText('How’s my job search going?');
    await expect(chat.locator('.msg.bot').last()).toContainText('Northwind hasn’t replied');
  });

  test('needs-your-attention shows at most 2 items, follow-up first', async ({ app }) => {
    const card = app.screen('today').locator('.card', { hasText: 'Needs your attention' });
    await expect(card.locator('.list-item')).toHaveCount(2);
    await expect(card.locator('.list-item').first()).toContainText('Northwind hasn’t replied in 11 days');
    await expect(card.locator('.list-item').nth(1)).toContainText('Orbit Learning interview in 3 days');
  });

  test('approving the Northwind follow-up removes it from attention', async ({ app }) => {
    await app.screen('today').locator('[data-act="wfollow"][data-id="a2"]').click();
    await expect(app.sheet).toContainText('Follow up: Northwind');
    await expect(app.sheet).toContainText('Nothing is sent until you approve it');
    await app.page.locator('#drOk').click();
    await expect(app.toast).toHaveText('Sent. 1 of 3 follow-ups this week.');
    await expect(app.screen('today')).not.toContainText('Northwind hasn’t replied');
  });

  test('top 3: check off, reopen, and add a task', async ({ app }) => {
    const s = app.screen('today');
    const first = s.locator('[data-act="wtoggle"][data-id="t1"]');
    await first.click();
    await expect(s.locator('[data-act="wtoggle"][data-id="t1"]')).toHaveAttribute('aria-pressed', 'true');
    await expect(app.toast).toHaveText('Done.');
    await s.locator('[data-act="wadd3"]').click();
    await app.page.locator('#t3In').fill('Send the Copperline thank-you');
    await app.page.locator('#t3Save').click();
    await expect(s).toContainText('Send the Copperline thank-you');
    await expect(s).not.toContainText('Edit the Lumen Labs cover letter'); // finished one made room
    await expect(s.locator('[data-act="wtoggle"]')).toHaveCount(3);
  });

  test('top 3: empty task is rejected', async ({ app }) => {
    const s = app.screen('today');
    await s.locator('[data-act="wtoggle"][data-id="t1"]').click();
    await s.locator('[data-act="wadd3"]').click();
    await app.page.locator('#t3Save').click();
    await expect(app.toast).toHaveText('Type the task first.');
    await expect(app.scrim).toHaveClass(/on/);
  });

  test('top 3: all three done shows the bonus message', async ({ app }) => {
    const s = app.screen('today');
    for (const id of ['t1', 't2', 't3']) await s.locator(`[data-act="wtoggle"][data-id="${id}"]`).click();
    await expect(app.toast).toHaveText('All three done. Anything else today is a bonus.');
  });

  test('I’m stuck breaks the cover letter into small steps', async ({ app }) => {
    await app.screen('today').locator('[data-act="wstuck"][data-id="t1"]').click();
    await expect(app.sheet).toContainText('Let’s make it smaller');
    await expect(app.sheet.locator('.list-item')).toHaveCount(4);
    await expect(app.sheet).toContainText('Open the file and the job post side by side.');
    await app.page.locator('#stGo').click();
    await expect(app.page.locator('#fxInt')).toHaveValue('Open the file and the job post side by side.');
  });

  test('next block: start, focus, finish marks it kept', async ({ app }) => {
    const s = app.screen('today');
    const title = (await s.locator('.next .title').textContent()).trim();
    await s.locator('.next [data-act="start"]').click();
    await app.page.locator('#fxGo').click();
    await expect(app.toast).toHaveText('Name the one thing first. It keeps the session honest.');
    await app.page.locator('#fxInt').fill('Send 2 applications');
    await app.page.locator('#fxGo').click();
    await expect(app.page.locator('#live')).toHaveClass(/on/);
    await expect(app.page.locator('#fxTime')).toHaveText(/^\d+:\d\d$/);
    await app.page.locator('#fxPark').fill('Reply to Sam');
    await app.page.locator('#fxParkBtn').click();
    await expect(app.page.locator('#fxParked')).toContainText('Reply to Sam');
    await app.page.locator('#fxEnd').click();
    await app.page.locator('[data-done="yes"]').click();
    await expect(app.page.locator('#live')).not.toHaveClass(/on/);
    const st = await app.state();
    expect(st.items.find(i => i.title === title).status).toBe('kept');
    await expect(s.locator('.next .title')).not.toHaveText(title);
  });

  test('next block: “Can’t today” moves it to tomorrow', async ({ app }) => {
    const s = app.screen('today');
    const title = (await s.locator('.next .title').textContent()).trim();
    await s.locator('.next [data-act="miss"]').click();
    await app.page.locator('#mvTomorrow').click();
    await expect(app.toast).toHaveText('Moved to tomorrow at 6pm.');
    const st = await app.state();
    expect(st.items.some(i => i.title.startsWith(title) && i.day === 2 && i.time === '18:00')).toBe(true);
  });
});
