import { createRequire } from 'module';
const require = createRequire('/Users/faisalshomemacmini/dev/flobase-capital-platform/e2e/');
const { chromium } = require('playwright');
import fs from 'fs';
import path from 'path';
const dir = '/Users/faisalshomemacmini/rea-work/usentry/docs/brand/astryx/logos';
const out = '/Users/faisalshomemacmini/rea-work/usentry/docs/brand/astryx/preview';
const browser = await chromium.launch();
for (const theme of ['light', 'dark']) {
  const page = await browser.newPage({ viewport: { width: 1024, height: 1024 }, deviceScaleFactor: 1 });
  for (const f of fs.readdirSync(dir).filter(f => f.endsWith('.svg'))) {
    const svg = fs.readFileSync(path.join(dir, f), 'utf8');
    const bg = theme === 'light' ? '#f3f6fa' : '#0a0a0b';
    await page.setContent('<html><body style="margin:0;background:' + bg + '">' + svg + '</body></html>');
    await page.screenshot({ path: path.join(out, f.replace('.svg', '-' + theme + '.png')), clip: {x:0,y:0,width:1024,height:1024} });
  }
  await page.close();
}
await browser.close();
console.log('rendered');
