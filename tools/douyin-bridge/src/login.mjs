// 一键登录：打开浏览器 → 你扫码 → 检测到登录态自动保存 → 退出
// 用法：npm run login
import { chromium } from 'playwright';
import fs from 'node:fs';
import path from 'node:path';

const PROFILE_DIR = new URL('../.profile', import.meta.url).pathname;
const COOKIE_FILE = path.join(PROFILE_DIR, 'cookies.txt');
const UA =
  'Mozilla/5.0 (Linux; Android 13; Pixel 7) AppleWebKit/537.36 ' +
  '(KHTML, like Gecko) Chrome/120.0.0.0 Mobile Safari/537.36';

const ctx = await chromium.launchPersistentContext(PROFILE_DIR, {
  headless: false,
  userAgent: UA,
  viewport: { width: 460, height: 900 },
  locale: 'zh-CN',
});
const page = ctx.pages()[0] || (await ctx.newPage());
await page.goto('https://www.douyin.com/', { waitUntil: 'domcontentloaded' });
console.log('浏览器已打开，请扫码登录（最多等 5 分钟）…');

const LOGIN_KEYS = ['sessionid', 'sessionid_ss', 'sid_tt', 'passport_assist_user'];
const deadline = Date.now() + 5 * 60 * 1000;
let saved = false;

while (Date.now() < deadline) {
  await new Promise((r) => setTimeout(r, 2500));
  const cookies = await ctx.cookies('https://www.douyin.com');
  const map = Object.fromEntries(cookies.map((c) => [c.name, c.value]));
  if (LOGIN_KEYS.some((k) => map[k])) {
    fs.mkdirSync(PROFILE_DIR, { recursive: true });
    fs.writeFileSync(
      COOKIE_FILE,
      Object.entries(map).map(([k, v]) => `${k}=${v}`).join('; '),
    );
    console.log(`✅ 登录成功，已保存 ${Object.keys(map).length} 个 cookie`);
    saved = true;
    break;
  }
}

await ctx.close();
if (!saved) {
  console.error('❌ 超时没检测到登录态，重跑 npm run login');
  process.exit(1);
}
