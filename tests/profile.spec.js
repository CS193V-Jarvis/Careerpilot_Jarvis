const { test, expect } = require('./fixtures');

test.describe('Career profile', () => {
  test.beforeEach(async ({ app }) => { await app.go('profile'); });

  test('shows Olivia, goals, preferences, skills, strengths', async ({ app }) => {
    const s = app.screen('profile');
    await expect(s).toContainText('Olivia');
    await expect(s).toContainText('Junior, Cognitive Science');
    await expect(s.locator('.nutr')).toHaveCount(3);
    await expect(s).toContainText('3 of 5 stories');
    await expect(s).toContainText('0 of 7 practiced');
    await expect(s).toContainText('Furthest stage so far: Interview');
    await expect(s.locator('[data-act="cskill"]')).toHaveCount(6);
    await expect(s).toContainText('Turns messy feedback into a clear plan');
  });

  test('tapping skill dots cycles the level 3 → 1 → 2 → 3', async ({ app }) => {
    const dots = () => app.screen('profile').locator('[data-act="cskill"][data-id="0"]');
    await expect(dots()).toHaveAttribute('aria-label', /level 3 of 3/);
    await dots().click();
    await expect(dots()).toHaveAttribute('aria-label', /level 1 of 3/);
    await expect(dots().locator('i.on')).toHaveCount(1);
    await dots().click();
    await expect(dots()).toHaveAttribute('aria-label', /level 2 of 3/);
    await dots().click();
    await expect(dots()).toHaveAttribute('aria-label', /level 3 of 3/);
  });

  test('add a skill, and empty skill is rejected', async ({ app }) => {
    await app.screen('profile').locator('[data-act="caddskill"]').click();
    await app.page.locator('#skOk').click();
    await expect(app.toast).toHaveText('Type the skill first.');
    await app.page.locator('#skIn').fill('Prototyping');
    await app.page.locator('#skOk').click();
    await expect(app.screen('profile').locator('[data-act="cskill"]')).toHaveCount(7);
    await expect(app.screen('profile')).toContainText('Prototyping');
  });

  test('cancel leaves the skills unchanged', async ({ app }) => {
    await app.screen('profile').locator('[data-act="caddskill"]').click();
    await app.page.locator('#skIn').fill('Nope');
    await app.page.locator('#skNo').click();
    await expect(app.scrim).not.toHaveClass(/on/);
    await expect(app.screen('profile')).not.toContainText('Nope');
  });

  test('edit profile updates the name everywhere and splits lists', async ({ app }) => {
    await app.screen('profile').locator('[data-act="cedit"]').click();
    await expect(app.page.locator('#pfN')).toHaveValue('Olivia');
    await app.page.locator('#pfN').fill('Esther');
    await app.page.locator('#pfR').fill('Data Analyst Intern,  UX Researcher , ');
    await app.page.locator('#pfOk').click();
    await expect(app.toast).toHaveText('Profile saved.');
    const s = app.screen('profile');
    await expect(s).toContainText('Esther');
    await expect(s.locator('.chip.agent')).toHaveText(['Data Analyst Intern', 'UX Researcher']);
    await app.go('today');
    await expect(app.page.locator('.db-hello h1')).toHaveText('Good morning, Esther');
  });

  test('a blank name keeps the old name', async ({ app }) => {
    await app.screen('profile').locator('[data-act="cedit"]').click();
    await app.page.locator('#pfN').fill('   ');
    await app.page.locator('#pfOk').click();
    await expect(app.screen('profile')).toContainText('Olivia');
  });

  test('typed HTML is shown as text, never run', async ({ app }) => {
    let dialog = false;
    app.page.on('dialog', d => { dialog = true; d.dismiss(); });
    await app.screen('profile').locator('[data-act="caddskill"]').click();
    await app.page.locator('#skIn').fill('<img src=x onerror=alert(1)>');
    await app.page.locator('#skOk').click();
    await expect(app.screen('profile')).toContainText('<img src=x onerror=alert(1)>');
    await expect(app.screen('profile').locator('img')).toHaveCount(0);
    expect(dialog).toBe(false);
  });
});
