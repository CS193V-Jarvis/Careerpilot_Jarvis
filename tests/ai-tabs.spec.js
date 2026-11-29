// The AI chat names "the app tab that does it", from a list in its instructions. That list is written
// twice: once for Apple Intelligence on the phone (ios/CareerPilot/AI/AIPrompts.swift) and once for the
// cloud AI (server/agent/src/prompts.ts). When the Resume tab was hidden, both lists still named it, so
// the AI sent students to a tab that wasn't there (issue #127).
//
// These checks read the iPhone app's real tab bar (ios/CareerPilot/ContentView.swift) and fail if either
// list names a tab the app doesn't have, leaves one out, or the two lists differ. No browser is needed.
const { test, expect } = require('@playwright/test');
const fs = require('fs');
const path = require('path');

const root = path.join(__dirname, '..');
const read = (file) => fs.readFileSync(path.join(root, file), 'utf8');

const PROMPTS = {
  'Apple Intelligence (AIPrompts.swift)': 'ios/CareerPilot/AI/AIPrompts.swift',
  'cloud AI (server/agent/src/prompts.ts)': 'server/agent/src/prompts.ts',
};

/** The tab names on the app's tab bar, in order: every `.tabItem { Label("Home", ...) }`. */
function appTabs() {
  const source = read('ios/CareerPilot/ContentView.swift');
  return [...source.matchAll(/\.tabItem\s*\{\s*Label\("([^"]+)"/g)].map((m) => m[1]);
}

/** The tab names in an instruction's "The app has exactly five tabs: Home (...), ..." sentence. */
function promptTabs(file) {
  const flat = read(file).replace(/\s+/g, ' ');
  const sentence = flat.match(/The app has exactly (\w+) tabs: (.*?)\. There is no/);
  if (!sentence) return null;
  const names = [...sentence[2].matchAll(/(?:^|\), )([A-Z][A-Za-z]*) \(/g)].map((m) => m[1]);
  return { count: sentence[1], names };
}

const NUMBER_WORDS = ['zero', 'one', 'two', 'three', 'four', 'five', 'six', 'seven', 'eight', 'nine'];

test.describe('AI instructions name only real tabs (issue #127)', () => {
  // These read files, not pages, so one browser project is enough.
  test.skip(() => test.info().project.name !== 'desktop', 'Runs once');

  test('the app tab bar is readable', () => {
    expect(appTabs().length).toBeGreaterThan(0);
  });

  for (const [name, file] of Object.entries(PROMPTS)) {
    test(`${name} lists exactly the app's tabs`, () => {
      const tabs = appTabs();
      const listed = promptTabs(file);
      expect(listed, `${file} should say "The app has exactly N tabs: ... There is no ..."`).not.toBeNull();
      expect([...listed.names].sort()).toEqual([...tabs].sort());
      expect(listed.count).toBe(NUMBER_WORDS[tabs.length]);
    });

    test(`${name} never sends students to the hidden Resume tab`, () => {
      const flat = read(file).replace(/\s+/g, ' ');
      // "There is no Resume tab" is the one allowed mention.
      const mentions = flat.replace(/There is no Resume tab/g, '').match(/Resume \(|Resume tab/g);
      expect(mentions).toBeNull();
    });
  }

  test('both AI instructions list the same tabs', () => {
    const [phone, cloud] = Object.values(PROMPTS).map(promptTabs);
    expect(phone.names).toEqual(cloud.names);
  });
});
