const { test, expect } = require('./fixtures');

test.describe('Interview prep', () => {
  test.beforeEach(async ({ app }) => { await app.go('interview'); });

  test('lists both upcoming interviews in date order', async ({ app }) => {
    const cards = app.screen('interview').locator('.card.next');
    await expect(cards).toHaveCount(2);
    await expect(cards.nth(0)).toContainText('Orbit Learning');
    await expect(cards.nth(0)).toContainText('In 3 days');
    await expect(cards.nth(1)).toContainText('Fieldnote');
  });

  test('readiness starts at 0/7 with 3 stories and 7 questions', async ({ app }) => {
    const s = app.screen('interview');
    await expect(s).toContainText('0/7');
    await expect(s.locator('[data-act="cpractice"]')).toHaveCount(7);
    await expect(s.locator('[data-act="cstory"]')).toHaveCount(3);
  });

  test('practice a question: tip, rating, and story count', async ({ app }) => {
    const s = app.screen('interview');
    await s.locator('[data-act="cpractice"][data-id="q1"]').click();
    await expect(app.page.locator('#pqTipT')).toBeHidden();
    await app.page.locator('#pqTip').click();
    await expect(app.page.locator('#pqTipT')).toBeVisible();
    await expect(app.page.locator('#pqTipT')).toContainText('Growing StudyLoop to 600 users');
    await app.page.locator('[data-rate="strong"]').click();
    await expect(app.toast).toHaveText('Strong. Move on to the next one.');
    await expect(s).toContainText('1/7');
    await expect(s.locator('[data-act="cpractice"][data-id="q1"]')).toHaveText('Again');
    await expect(s).toContainText('Last time: Strong');
    await expect(s.locator('[data-act="cstory"][data-id="s1"]')).toContainText('practiced 3×');
  });

  for (const [rate, msg] of [['okay', 'Okay is a good start.'], ['shaky', 'Shaky is normal.']]) {
    test(`rating “${rate}” gives encouragement`, async ({ app }) => {
      await app.screen('interview').locator('[data-act="cpractice"][data-id="q5"]').click();
      await app.page.locator(`[data-rate="${rate}"]`).click();
      await expect(app.toast).toContainText(msg);
    });
  }

  test('practicing all 7 completes the goal on the profile', async ({ app }) => {
    for (let i = 1; i <= 7; i++) {
      await app.screen('interview').locator(`[data-act="cpractice"][data-id="q${i}"]`).click();
      await app.page.locator('[data-rate="okay"]').click();
    }
    await expect(app.screen('interview')).toContainText('7/7');
    await app.go('profile');
    await expect(app.screen('profile')).toContainText('7 of 7 practiced');
    await app.go('today');
    await expect(app.page.locator('.db-stat').nth(2).locator('b')).toHaveText('2');
  });

  test('open a story and practice it out loud', async ({ app }) => {
    await app.screen('interview').locator('[data-act="cstory"][data-id="s3"]').click();
    await expect(app.sheet).toContainText('Missing a deadline and recovering');
    await expect(app.sheet).toContainText('I now pad my estimates by 50%');
    await app.page.locator('#stPr').click();
    await expect(app.toast).toHaveText('Practiced 1×.');
  });

  test('add a story; a name is required', async ({ app }) => {
    const s = app.screen('interview');
    await s.locator('[data-act="caddstory"]').click();
    await app.page.locator('#nsOk').click();
    await expect(app.toast).toHaveText('Give the story a name first.');
    await app.page.locator('#nsT').fill('Running the club fundraiser');
    await app.page.locator('#nsR').fill('Raised $2,000');
    await app.page.locator('#nsOk').click();
    await expect(s.locator('[data-act="cstory"]')).toHaveCount(4);
    await expect(s).toContainText('Running the club fundraiser');
  });

  test('prep brief: book prep time shows “Prep booked”', async ({ app }) => {
    const s = app.screen('interview');
    await s.locator('[data-act="wbrief"][data-id="a4"]').click();
    await expect(app.sheet).toContainText('Interview brief: Orbit Learning');
    await expect(app.sheet).toContainText('Makes study tools for high schools');
    await app.page.locator('#brBook').click();
    await expect(app.toast).toContainText('Booked');
    await expect(s.locator('.card.next').first()).toContainText('Prep booked');
    // and the dashboard stops nagging about the brief
    await app.go('today');
    await expect(app.screen('today')).not.toContainText('Your prep brief is ready');
  });

  test('prep brief: drafts a thank-you note', async ({ app }) => {
    await app.screen('interview').locator('[data-act="wbrief"][data-id="a7"]').click();
    await app.page.locator('#brThanks').click();
    await expect(app.sheet).toContainText('Thank-you: Fieldnote');
    await app.page.locator('#drOk').click();
    await expect(app.toast).toHaveText('Saved. I’ll remind you to send it right after.');
  });
});
