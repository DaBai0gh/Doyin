// 抖音开放平台（DOP）OpenAPI 封装
// 文档：https://developer.open-douyin.com/docs/resource/zh-CN/dop/develop/openapi/list
//
// 这条链路是「正规」的那条：有 client_key/client_secret + 用户授权，就能合法地
// 读用户信息、上传视频、发布视频、拉视频数据。不需要 a_bogus。
import fs from 'node:fs';
import path from 'node:path';
import { PROFILE_DIR } from './browser.mjs';

const API = 'https://open.douyin.com';
const TOKEN_FILE = path.join(PROFILE_DIR, 'dop-token.json');

function envFile() {
  const p = path.join(PROFILE_DIR, '..', '.env');
  const out = {};
  if (fs.existsSync(p)) {
    for (const line of fs.readFileSync(p, 'utf8').split('\n')) {
      const m = line.match(/^\s*([A-Z_]+)\s*=\s*(.*)\s*$/);
      if (m) out[m[1]] = m[2].replace(/^["']|["']$/g, '');
    }
  }
  return out;
}

export function config() {
  const f = envFile();
  return {
    clientKey: process.env.DOUYIN_CLIENT_KEY || f.DOUYIN_CLIENT_KEY || '',
    clientSecret: process.env.DOUYIN_CLIENT_SECRET || f.DOUYIN_CLIENT_SECRET || '',
    redirectUri:
      process.env.DOUYIN_REDIRECT_URI || f.DOUYIN_REDIRECT_URI || 'http://127.0.0.1:8080/dop/callback',
    scope: process.env.DOUYIN_SCOPE || f.DOUYIN_SCOPE ||
      'user_info,video.create,video.list,video.data,video.delete,fans.list',
  };
}

export function loadToken() {
  try {
    return JSON.parse(fs.readFileSync(TOKEN_FILE, 'utf8'));
  } catch {
    return null;
  }
}

export function saveToken(t) {
  fs.mkdirSync(PROFILE_DIR, { recursive: true });
  fs.writeFileSync(TOKEN_FILE, JSON.stringify({ ...t, saved_at: Date.now() }, null, 2));
  return t;
}

/** 第一步：生成授权页地址，用户浏览器打开 → 扫码/确认 → 回调带 code */
export function authUrl() {
  const c = config();
  const qs = new URLSearchParams({
    client_key: c.clientKey,
    response_type: 'code',
    scope: c.scope,
    redirect_uri: c.redirectUri,
    state: 'douying',
  });
  return `https://open.douyin.com/platform/oauth/connect/?${qs.toString()}`;
}

/** 第二步：code 换 access_token */
export async function exchange(code) {
  const c = config();
  const res = await fetch(`${API}/oauth/access_token/`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
    body: new URLSearchParams({
      client_key: c.clientKey,
      client_secret: c.clientSecret,
      code,
      grant_type: 'authorization_code',
    }).toString(),
  });
  const j = await res.json();
  const d = j.data || {};
  if (!d.access_token) throw new Error(j.message || j.data?.description || '换 token 失败');
  return saveToken({
    access_token: d.access_token,
    refresh_token: d.refresh_token,
    open_id: d.open_id,
    scope: d.scope,
    expires_at: Date.now() + (d.expires_in || 0) * 1000,
    refresh_expires_at: Date.now() + (d.refresh_expires_in || 0) * 1000,
  });
}

/** 快过期就刷新（open_id 是主键，换号只影响 open_id 不影响 user_id） */
export async function ensureToken() {
  const t = loadToken();
  if (!t?.access_token) throw new Error('还没授权：先打开 /dop/url 授权');
  if (t.expires_at && t.expires_at - Date.now() > 5 * 60 * 1000) return t;

  const c = config();
  const res = await fetch(`${API}/oauth/refresh_token/`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
    body: new URLSearchParams({
      client_key: c.clientKey,
      grant_type: 'refresh_token',
      refresh_token: t.refresh_token,
    }).toString(),
  });
  const j = await res.json();
  const d = j.data || {};
  if (!d.access_token) return t; // 刷不动就先用旧的
  return saveToken({
    ...t,
    access_token: d.access_token,
    refresh_token: d.refresh_token || t.refresh_token,
    expires_at: Date.now() + (d.expires_in || 0) * 1000,
  });
}

async function call(method, p, { query = {}, json, form } = {}) {
  const t = await ensureToken();
  const qs = new URLSearchParams({
    open_id: t.open_id,
    access_token: t.access_token,
    ...Object.fromEntries(Object.entries(query).map(([k, v]) => [k, String(v)])),
  });
  const res = await fetch(`${API}${p}?${qs.toString()}`, {
    method,
    headers: form
      ? {}
      : { 'Content-Type': 'application/json' },
    body: form || (json ? JSON.stringify(json) : undefined),
  });
  const j = await res.json();
  const err = j.extra?.error_code ?? j.data?.error_code ?? 0;
  if (err && err !== 0) {
    throw new Error(`DOP 返回错误 ${err}: ${j.extra?.description || j.data?.description || ''}`);
  }
  return j.data ?? j;
}

export const me = () => call('GET', '/api/douyin/v1/user/user_info/');
export const fansList = (cursor = 0, count = 20) =>
  call('GET', '/api/douyin/v1/user/fans_list/', { query: { cursor, count } });
export const followingList = (cursor = 0, count = 20) =>
  call('GET', '/api/douyin/v1/user/following_list/', { query: { cursor, count } });
export const videoList = (cursor = 0, count = 20) =>
  call('GET', '/api/douyin/v1/video/video_list/', { query: { cursor, count } });
export const videoData = (itemIds) =>
  call('POST', '/api/douyin/v1/video/video_data/', { json: { item_ids: itemIds } });
export const deleteVideo = (itemId) =>
  call('POST', '/api/douyin/v1/video/delete_video/', { json: { item_id: itemId } });

/** 上传本地视频文件，返回 video_id（分片接口是 upload_video_chunk，小文件用 upload_video 即可） */
export async function uploadVideo(filePath, fileName = 'video.mp4') {
  const t = await ensureToken();
  const buf = fs.readFileSync(filePath);
  const fd = new FormData();
  fd.append('video', new Blob([buf], { type: 'video/mp4' }), fileName);

  const qs = new URLSearchParams({ open_id: t.open_id, access_token: t.access_token });
  const res = await fetch(`${API}/api/douyin/v1/video/upload_video/?${qs.toString()}`, {
    method: 'POST',
    body: fd,
  });
  const j = await res.json();
  const err = j.extra?.error_code ?? 0;
  if (err) throw new Error(`上传失败 ${err}: ${j.extra?.description || ''}`);
  const videoId = j.data?.video?.video_id;
  if (!videoId) throw new Error('上传成功但没拿到 video_id');
  return videoId;
}

/** 用 video_id 创建作品（发布） */
export async function createVideo({ videoId, text, atUsers = [], poiId }) {
  return call('POST', '/api/douyin/v1/video/create_video/', {
    json: {
      video_id: videoId,
      text,
      at_users: atUsers,
      ...(poiId ? { poi_id: poiId } : {}),
    },
  });
}

/** 一步到位：传文件 + 发布 */
export async function publishFile(filePath, text, fileName) {
  const videoId = await uploadVideo(filePath, fileName);
  return createVideo({ videoId, text });
}
