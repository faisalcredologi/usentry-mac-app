import { createRequire } from 'module';
const require = createRequire('/Users/faisalshomemacmini/dev/flobase-capital-platform/e2e/');
const { chromium } = require('playwright');
const url = 'file:///Users/faisalshomemacmini/rea-work/usentry/docs/brand/astryx/board/board.html';
const browser = await chromium.launch();
for (const mode of ['light', 'dark']) {
  const page = await browser.newPage({ viewport: { width: 1440, height: 1000 }, deviceScaleFactor: 1 });
  await page.goto(url + (mode === 'dark' ? '#dark' : ''));
  await page.waitForTimeout(800);
  await page.screenshot({ path: `preview/astryx-board-${mode}.png`, fullPage: true });
  await page.close();
}
await browser.close();
console.log('shot');
