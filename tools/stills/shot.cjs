// node shot.cjs <out.png> <cast> <view> [width height scale]
const { chromium } = require('playwright');
(async () => {
  const [out, cast, view = 'front', w = '1600', h = '900', s = '1', extra = ''] = process.argv.slice(2);
  const b = await chromium.launch({ args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
  const p = await b.newPage({ viewport: { width: +w, height: +h }, deviceScaleFactor: +s });
  const logs = []; p.on('console', m => logs.push(m.text())); p.on('pageerror', e => logs.push('ERR ' + e.message));
  await p.goto(`http://127.0.0.1:8099/index.html?cast=${encodeURIComponent(cast)}&view=${view}${extra}`);
  await p.waitForFunction(() => window.__ready, null, { timeout: 120000 }).catch(() => {});
  console.log(JSON.stringify(await p.evaluate(() => window.__info)), logs.filter(l => !l.includes('GPU stall')).slice(0, 5).join(' | '));
  await p.screenshot({ path: out }); await b.close();
})();
