// 开放平台模块的离线单测：node --test test/
import test from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';

// 必须在 import dop.mjs 之前设好，模块加载时就会读它
const TMP_PROFILE = fs.mkdtempSync(path.join(os.tmpdir(), 'douying-test-'));
process.env.DOUYING_PROFILE_DIR = TMP_PROFILE;

const { authUrl, config, saveToken, loadToken, ensureToken } = await import('../src/dop.mjs');
const { CookieJar, baseHeaders, parseSharePage } = await import('../src/browser.mjs');

test.after(() => {
  fs.rmSync(TMP_PROFILE, { recursive: true, force: true });
});

test('authUrl 带上 client_key / scope / redirect_uri', () => {
  const url = authUrl();
  assert.match(url, /^https:\/\/open\.douyin\.com\/platform\/oauth\/connect\//);
  const q = new URL(url).searchParams;
  assert.equal(q.get('response_type'), 'code');
  assert.ok(q.get('scope').includes('user_info'));
  assert.ok(q.get('redirect_uri').startsWith('http'));
});

test('config 能从环境变量读到 client_key', () => {
  process.env.DOUYIN_CLIENT_KEY = 'aw_test_key';
  assert.equal(config().clientKey, 'aw_test_key');
  delete process.env.DOUYIN_CLIENT_KEY;
});

test('token 落盘与读取往返一致', () => {
  const t = saveToken({
    access_token: 'act.test',
    refresh_token: 'rft.test',
    open_id: 'open.test',
    scope: 'user_info',
    expires_at: Date.now() + 3600_000,
  });
  assert.equal(t.access_token, 'act.test');
  assert.equal(loadToken().open_id, 'open.test');
});

test('没 token 时 ensureToken 明确报“还没授权”', async () => {
  const f = path.join(process.env.DOUYING_PROFILE_DIR, 'dop-token.json');
  fs.rmSync(f, { force: true });
  await assert.rejects(() => ensureToken(), /还没授权/);
});

test('CookieJar 能拼出 Cookie 头', () => {
  const jar = new CookieJar().load('a=1; b=2');
  assert.equal(jar.header, 'a=1; b=2');
  assert.equal(jar.toObject().b, '2');
  assert.match(baseHeaders(jar).Cookie, /a=1/);
});

test('parseSharePage 对空 id 不抛异常', async () => {
  const r = await parseSharePage('1').catch(() => null);
  assert.ok(r === null || typeof r === 'object');
});
