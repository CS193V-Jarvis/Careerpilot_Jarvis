const { test, expect } = require('./fixtures');

test.describe('Resume & cover letters', () => {
  test.beforeEach(async ({ app }) => { await app.go('resume'); });

  test('shows version 4 with 3 of 5 strong lines', async ({ app }) => {
    const s = app.screen('resume');
    await expect(s).toContainText('Resume · version 4');
    await expect(s).toContainText('3/5 strong');
    await expect(s.locator('[data-act="cbullet"]')).toHaveCount(2);
  });

  test('make a line stronger: bumps version and strong count', async ({ app }) => {
    const s = app.screen('resume');
    await s.locator('[data-act="cbullet"][data-id="b3"]').click();
    await expect(app.sheet).toContainText('Helped with research on student motivation.');
    await expect(app.page.locator('#blIn')).toHaveValue(/Coded 240 survey responses/);
    await app.page.locator('#blIn').fill('Coded 200 survey responses for the lab.');
    await app.page.locator('#blOk').click();
    await expect(app.toast).toHaveText('Saved as version 5.');
    await expect(s).toContainText('Resume · version 5');
    await expect(s).toContainText('4/5 strong');
    await expect(s).toContainText('Coded 200 survey responses for the lab.');
    await expect(s.locator('[data-act="cbullet"][data-id="b3"]')).toHaveCount(0);
  });

  test('“Keep mine” changes nothing', async ({ app }) => {
    await app.screen('resume').locator('[data-act="cbullet"][data-id="b4"]').click();
    await app.page.locator('#blNo').click();
    await expect(app.screen('resume')).toContainText('3/5 strong');
    await expect(app.screen('resume')).toContainText('Responsible for customer service.');
  });

  test('tailoring shows keyword matches and switches roles', async ({ app }) => {
    const s = app.screen('resume');
    await expect(s.locator('[data-act="ctailor"]')).toHaveCount(4);
    await expect(s).toContainText('3 of 5 keywords from the Lumen Labs post');
    await expect(s.locator('[data-act="ctailor"][data-id="a1"]')).toHaveAttribute('aria-pressed', 'true');
    await s.locator('[data-act="ctailor"][data-id="a3"]').click();
    await expect(s).toContainText('keywords from the Kestrel Health post');
    await expect(s.locator('[data-act="ctailor"][data-id="a3"]')).toHaveAttribute('aria-pressed', 'true');
    await expect(s.locator('[data-act="ctailor"][data-id="a1"]')).toHaveAttribute('aria-pressed', 'false');
  });

  test('strengthening a line can raise the keyword match', async ({ app }) => {
    const s = app.screen('resume');
    await s.locator('[data-act="cbullet"][data-id="b4"]').click();
    await app.page.locator('#blIn').fill('Ran A/B testing on the café menu with 3 stakeholders.');
    await app.page.locator('#blOk').click();
    await expect(s).toContainText('5 of 5 keywords from the Lumen Labs post');
  });

  test('cover letters: saved roles can be drafted and marked applied', async ({ app }) => {
    const s = app.screen('resume');
    await expect(s.locator('[data-act="wcover"]')).toHaveCount(2);
    await s.locator('[data-act="wcover"][data-id="a1"]').click();
    await expect(app.sheet).toContainText('Cover letter: Lumen Labs');
    await expect(app.sheet).toContainText('Dear Lumen Labs team');
    await app.page.locator('#drOk').click();
    await expect(app.sheet).toContainText('How long did it take?');
    await app.page.locator('[data-m="45"]').click();
    await expect(app.toast).toContainText('Applied.');
    await expect(s.locator('[data-act="wcover"]')).toHaveCount(1);
    const st = await app.state();
    expect(st.work.apps.find(a => a.id === 'a1').stage).toBe('applied');
    expect(st.work.calib.find(c => c.k === 'Application').actual).toContain(45);
  });
});
