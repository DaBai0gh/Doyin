#!/usr/bin/env node
// 桥接服务体检：一条命令告诉你「现在哪些接口能用、缺什么」
// 用法：node scripts/selfcheck.mjs [http://127.0.0.1:8080]
import fs from 'node:fs';
import path from 'node:path';

const BRIDGE = process.argv[2] || 'http://127.0.0.1:8080';
const ROOT = new URL('..', import.meta.url).pathname;
const PROFILE = path.join(ROOT, '.profile');
const COOKIE_FILE = path.join(PROFILE, 'cookies.txt');
const TOKEN_FILE = path.join(PROFILE, 'dop-token.json');
const UA =
  'Mozilla/5.0 (Linux; Android 13; Pixel 7) AppleWebKit/537.36 ' +
  '(KHTML, like Gecko) Chrome/120.0.0.0 Mobile Safari/537.36';

const rows = [];
const add = (name, state, detail = '') => rows.push({ name, state, detail });

function readCookies() {
  try {
    return fs.readFileSync(COOKIE_FILE, 'utf8');
  } catch {
    return '';
  }
}

async function timed(fn) {
  const t0 = Date.now();
  try {
    const v = await fn();
    return { ok: true, v, ms: Date.now() - t0 };
  } catch (e) {
    return { ok: false, e: String(e.message || e), ms: Date.now() - t0 };
  }
}

// 1) 运行环境
add('Node 版本', process.version >= 'v18' ? 'ok' : 'fail', process.version);

let playwright = false;
try {
  await import('playwright');
  playwright = true;
} catch {
  playwright = false;
}
add(
  'playwright',
  playwright ? 'ok' : 'warn',
  playwright ? '已安装（浏览器上下文签名可用）' : '未安装 → npm i -D playwright && npx playwright install chromium',
);

// 2) 登录态
const cookieStr = readCookies();
const cookieMap = Object.fromEntries(
  cookieStr
    .split(';')
    .map((s) => s.trim())
    .filter(Boolean)
    .map((s) => {
      const i = s.indexOf('=');
      return [s.slice(0, i), s.slice(i + 1)];
    }),
);
const loggedIn = ['sessionid', 'sessionid_ss', 'sid_tt'].some((k) => cookieMap[k]);
add('抖音登录态', loggedIn ? 'ok' : 'fail', loggedIn ? `${Object.keys(cookieMap).length} 个 cookie` : '没有 sessionid → npm run login');

// 3) 免签名接口（不需要登录也该通）
const hot = await timed(async () => {
  const r = await fetch(
    'https://www.douyin.com/aweme/v1/web/hot/search/list/?device_platform=webapp&aid=6383&detail_list=1',
    { headers: { 'User-Agent': UA, Referer: 'https://www.douyin.com/' } },
  );
  const j = await r.json();
  const n = (j?.data?.word_list || []).length;
  if (!n) throw new Error('返回空列表');
  return `${n} 条热词`;
});
add('热榜（免签名）', hot.ok ? 'ok' : 'fail', hot.ok ? `${hot.v} · ${hot.ms}ms` : hot.e);

// 4) 分享页解析（拿播放地址）
const share = await timed(async () => {
  const r = await fetch('https://www.iesdouyin.com/share/video/1/', {
    headers: { 'User-Agent': UA, Referer: 'https://www.douyin.com/' },
  });
  if (!r.ok) throw new Error(`HTTP ${r.status}`);
  return `HTTP ${r.status}`;
});
add('分享页（免签名）', share.ok ? 'ok' : 'fail', share.ok ? share.v : share.e);

// 5) 需要登录态的接口
if (loggedIn) {
  const feed = await timed(async () => {
    const r = await fetch(
      'https://www.douyin.com/aweme/v1/web/tab/feed/?device_platform=webapp&aid=6383&count=5&refresh_index=1',
      { headers: { 'User-Agent': UA, Referer: 'https://www.douyin.com/', Cookie: cookieStr } },
    );
    const txt = await r.text();
    if (/Argus|Uifid/i.test(txt)) throw new Error('被 Argus 拦（IP 或 UIFID 问题）');
    const j = JSON.parse(txt || '{}');
    const n = (j.aweme_list || []).length;
    if (!n) throw new Error('返回空（多半缺 a_bogus，请用浏览器模式）');
    return `${n} 条`;
  });
  add('推荐流（需登录）', feed.ok ? 'ok' : 'fail', feed.ok ? `${feed.v} · ${feed.ms}ms` : feed.e);
} else {
  add('推荐流（需登录）', 'skip', '先登录');
}

// 6) 开放平台
let tok = null;
try {
  tok = JSON.parse(fs.readFileSync(TOKEN_FILE, 'utf8'));
} catch {
  tok = null;
}
if (!tok?.access_token) {
  add('开放平台授权', 'warn', '未授权 → 打开 /dop/url 授权一次');
} else {
  const left = Math.round(((tok.expires_at || 0) - Date.now()) / 60000);
  add(
    '开放平台授权',
    left > 0 ? 'ok' : 'warn',
    `open_id=${tok.open_id} 剩余 ${left} 分钟 · scope=${tok.scope}`,
  );
}

// 7) 桥服务是否在跑
const health = await timed(async () => {
  const r = await fetch(`${BRIDGE}/health`);
  const j = await r.json();
  return `browser=${j.browser} cookies=${j.cookies}`;
});
add('桥服务', health.ok ? 'ok' : 'warn', health.ok ? `${BRIDGE} · ${health.v}` : '没起（npm start）');

// 输出
const icon = { ok: '✅', warn: '⚠️ ', fail: '❌', skip: '⏭️ ' };
const width = Math.max(...rows.map((r) => [...r.name].length)) + 2;
console.log('\n抖影桥接服务体检\n' + '─'.repeat(52));
for (const r of rows) {
  const pad = '　'.repeat(Math.max(0, width - [...r.name].length));
  console.log(`${icon[r.state]} ${r.name}${pad} ${r.detail}`);
}
const bad = rows.filter((r) => r.state === 'fail').length;
console.log('─'.repeat(52));
console.log(bad === 0 ? '结论：能跑，去起服务吧。' : `结论：有 ${bad} 项要处理，见上面 ❌。`);
process.exit(bad === 0 ? 0 : 1);
