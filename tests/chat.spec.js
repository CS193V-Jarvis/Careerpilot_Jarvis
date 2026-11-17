const { test, expect } = require('./fixtures');

const ask = async (app, text) => {
  await app.page.locator('#voiceInput').fill(text);
  await app.page.locator('#voiceInput').press('Enter');
  await expect(app.page.locator('#chat .msg.me').last()).toHaveText(text);
};

test.describe('Career Pilot chat', () => {
  test.beforeEach(async ({ app }) => { await app.go('jobs'); });

  test('greets Olivia with career info and career suggestions', async ({ app }) => {
    await ask(app, 'Hello');
    const chat = app.page.locator('#chat');
    await expect(chat.locator('.msg.bot').first()).toContainText('Hi Olivia.');
    await expect(chat.locator('.msg.bot').first()).toContainText('Orbit Learning interview');
    await expect(chat.locator('.suggest button')).toHaveText(['Job search', 'Top 3', 'Focus session', 'I’m stuck', 'How did my week go?']);
  });

  test('job search answer reports progress and the overdue follow-up', async ({ app }) => {
    await ask(app, 'How is my job search going?');
    await expect(app.page.locator('#chat .msg.bot').last()).toContainText(/\d+ of 5 applications/);
    await expect(app.page.locator('#chat .msg.bot').last()).toContainText('Northwind');
  });

  test('“I’m stuck on …” adds a top-3 task and opens small steps', async ({ app }) => {
    await ask(app, 'I’m stuck on my cover letter');
    await expect(app.page.locator('#chat .msg.bot').last()).toContainText('Let’s make “my cover letter” smaller');
    await expect(app.sheet).toContainText('Let’s make it smaller');
  });

  test('suggestion chip sends its question', async ({ app }) => {
    await ask(app, 'Hi');
    await app.page.locator('#chat .suggest button', { hasText: 'Top 3' }).click();
    await expect(app.page.locator('#chat .msg.me').last()).toHaveText('What are my top 3 today?');
  });

  test('crisis messages get the fixed safety reply', async ({ app }) => {
    await ask(app, 'I want to kill myself');
    await expect(app.page.locator('#chat .msg.bot').last()).toContainText(/988|crisis/i);
  });

  test('empty messages are ignored', async ({ app }) => {
    await app.page.locator('#voiceInput').fill('   ');
    await app.page.locator('#voiceInput').press('Enter');
    await expect(app.page.locator('#chat .msg.me')).toHaveCount(0);
  });
});
