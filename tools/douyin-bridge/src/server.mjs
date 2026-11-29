import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';
import * as dop from './dop.mjs';
import {
  BrowserSession,
  CookieJar,
  httpRequest,
  parseSharePage,
  hasBrowser,
  PROFILE_DIR,
} from './browser.mjs';

const PORT = Number(process.env.PORT || 8080);
const COOKIE_FILE = path.join(PROFILE_DIR, 'cookies.txt');

const jar = new CookieJar();
if (fs.existsSync(COOKIE_FILE)) jar.load(fs.readFileSync(COOKIE_FILE, 'utf8'));

const wantLogin = process.argv.includes('--login');
const session = hasBrowser ? new BrowserSession({ headless: !wantLogin }) : null;

let ready = false;

async function boot() {
  if (!session) {
    console.log('[bridge] 没装 playwright，使用 cookie 模式（写操作可能被风控）');
    console.log('[bridge] cookie 文件：' + COOKIE_FILE);
    ready = true;
    return;
  }
  await session.boot();
  const ck = await session.cookies();
  jar.load(Object.entries(ck).map(([k, v]) => `${k}=${v}`).join('; '));
  fs.mkdirSync(PROFILE_DIR, { recursive: true });
  fs.writeFileSync(COOKIE_FILE, jar.header);
  console.log(`[bridge] 浏览器就绪，cookie ${Object.keys(ck).length} 项`);
  if (wantLogin) {
    console.log('[bridge] 请在打开的窗口里扫码登录，登录后按任意键继续…');
    await new Promise((r) => process.stdin.once('data', r));
    const after = await session.cookies();
    jar.load(Object.entries(after).map(([k, v]) => `${k}=${v}`).join('; '));
    fs.writeFileSync(COOKIE_FILE, jar.header);
    console.log('[bridge] 登录态已保存');
  }
  ready = true;
}

/** 统一请求入口：优先走浏览器上下文（自动签名），否则裸 HTTP */
async function call(p, params, opt = {}) {
  if (session && ready) {
    try {
      return await session.request(p, params, opt);
    } catch (e) {
      return { status_code: -1, error: String(e) };
    }
  }
  return httpRequest(jar)(p, params, opt);
}

const ok = (data) => ({ status_code: 0, data });

const routes = {
  // App 内网页登录后把 cookie 推过来
  'POST /auth/cookies': async (_q, b) => {
    const str = (b.cookie || '').toString();
    if (!str) return { status_code: 1, error: 'cookie 为空' };
    jar.load(str);
    fs.mkdirSync(PROFILE_DIR, { recursive: true });
    fs.writeFileSync(COOKIE_FILE, jar.header);
    let injected = 0;
    if (session && ready) {
      injected = await session.applyCookies(str).catch(() => 0);
    }
    const names = [...jar.map.keys()];
    const logged = ['sessionid', 'sessionid_ss', 'sid_tt'].some((k) => jar.map.has(k));
    return {
      status_code: logged ? 0 : 1,
      data: { cookies: names.length, injected, logged },
      error: logged ? undefined : '没看到 sessionid，可能还没登录成功',
    };
  },

  'GET /health': async () => ({
    ok: true,
    browser: hasBrowser,
    cookies: Object.keys(jar.toObject()).length,
    ready,
  }),

  'GET /hot': async () => {
    const j = await call('/aweme/v1/web/hot/search/list/', { detail_list: 1 });
    const words = j?.data?.word_list || [];
    return ok(
      words.map((w, i) => ({
        rank: i + 1,
        word: w.word,
        heat: w.hot_value,
        tag: w.label === 1 ? '新' : w.label === 2 ? '热' : w.label === 3 ? '爆' : null,
      })),
    );
  },

  'GET /feed': async (q) => {
    const j = await call('/aweme/v1/web/tab/feed/', {
      count: q.count || 10,
      refresh_index: q.cursor ? 2 : 1,
      tag_id: '',
      refer_id: '',
      gps_access: 0,
      address_book_access: 0,
    });
    return ok({ list: j.aweme_list || [], cursor: j.max_cursor, has_more: j.has_more });
  },

  'GET /following': async (q) => {
    const j = await call('/aweme/v1/web/feed/follow/', {
      count: q.count || 10,
      max_cursor: q.cursor || 0,
      min_cursor: 0,
      pull_type: 1,
    });
    return ok({ list: j.aweme_list || [], cursor: j.max_cursor, has_more: j.has_more });
  },

  'GET /detail': async (q) => {
    const j = await call('/aweme/v1/web/aweme/detail/', { aweme_id: q.aweme_id });
    if (j?.aweme_detail) return ok({ detail: j.aweme_detail });
    // 兜底：分享页解析（无签名也能拿播放地址）
    const share = await parseSharePage(q.aweme_id);
    return share ? ok({ detail: { ...share, _source: 'share' } }) : { status_code: 1, error: '拿不到详情' };
  },

  'GET /comments': async (q) => {
    const j = await call('/aweme/v1/web/comment/list/', {
      aweme_id: q.aweme_id,
      cursor: q.cursor || 0,
      count: 20,
      item_type: 0,
    });
    return ok({ list: j.comments || [], cursor: j.cursor, has_more: j.has_more });
  },

  'GET /replies': async (q) => {
    const j = await call('/aweme/v1/web/comment/list/reply/', {
      item_id: q.aweme_id,
      comment_id: q.comment_id,
      cursor: q.cursor || 0,
      count: 20,
    });
    return ok({ list: j.comments || [], cursor: j.cursor, has_more: j.has_more });
  },

  'GET /search': async (q) => {
    if (q.type === 'user') {
      const j = await call('/aweme/v1/web/discover/search/', {
        keyword: q.keyword,
        search_channel: 'aweme_user_web',
        offset: q.cursor || 0,
        count: 20,
        type: 1,
      });
      return ok({ list: j.user_list || [], cursor: j.cursor, has_more: j.has_more });
    }
    const j = await call('/aweme/v1/web/search/item/', {
      keyword: q.keyword,
      search_channel: 'aweme_general',
      offset: q.cursor || 0,
      count: 20,
      query_correct_type: 1,
      is_filter_search: 0,
    });
    return ok({ list: j.data || [], cursor: j.cursor, has_more: j.has_more });
  },

  'GET /suggest': async (q) => {
    const j = await call('/aweme/v1/web/search/sug/', { keyword: q.keyword });
    return ok(j.data || []);
  },

  'GET /user': async (q) => {
    const j = await call('/aweme/v1/web/user/profile/other/', {
      sec_user_id: q.sec_uid,
      publish_video_strategy_type: 2,
    });
    return ok(j.user || null);
  },

  'GET /user/videos': async (q) => {
    const path =
      q.tab === 'liked'
        ? '/aweme/v1/web/aweme/favorite/'
        : q.tab === 'collect'
          ? '/aweme/v1/web/aweme/collect/list/'
          : '/aweme/v1/web/aweme/post/';
    const j = await call(path, { sec_user_id: q.sec_uid, max_cursor: q.cursor || 0, count: 20 });
    return ok({ list: j.aweme_list || [], cursor: j.max_cursor, has_more: j.has_more });
  },

  'GET /me': async () => {
    const j = await call('/aweme/v1/web/im/user/info/', {});
    return ok(j.user || null);
  },

  'GET /conversations': async (q) => {
    const j = await call('/aweme/v1/web/im/conversation/list/', {
      cursor: q.cursor || 0,
      count: 20,
    });
    return ok({ list: j.conversations || [], cursor: j.cursor, has_more: j.has_more });
  },

  'GET /messages': async (q) => {
    const j = await call('/aweme/v1/web/im/message/list/', {
      conversation_id: q.session_id,
      cursor: q.cursor || 0,
      count: 20,
    });
    return ok({ list: j.messages || [], cursor: j.cursor, has_more: j.has_more });
  },

  'GET /notifications': async () => {
    const j = await call('/aweme/v1/web/notice/list/', {});
    return ok(j.notice_list || []);
  },

  // ---------- 写操作 ----------
  'GET /live': async (q) => {
    const j = await call('/webcast/feed/', {
      count: q.count || 10,
      channel: 'web',
      type: 1,
      tag_id: '',
      is_draw: 1,
      live_id: 1,
    });
    return ok(j.data || []);
  },

  'POST /like': async (_q, b) =>
    call('/aweme/v1/web/commit/item/digg/', { aweme_id: b.aweme_id, type: b.like ? 1 : 0 }, { method: 'POST' }),

  'POST /collect': async (_q, b) =>
    call('/aweme/v1/web/aweme/collect/', { aweme_id: b.aweme_id, action: b.collect ? 1 : 0 }, { method: 'POST' }),

  'POST /follow': async (_q, b) =>
    call('/aweme/v1/web/commit/follow/user/', { user_id: b.uid, type: b.follow ? 1 : 0, sec_user_id: b.sec_uid }, { method: 'POST' }),

  'POST /comment': async (_q, b) =>
    call(
      '/aweme/v1/web/comment/publish/',
      { aweme_id: b.aweme_id, text: b.text, reply_id: b.reply_id, text_extra: '[]' },
      { method: 'POST' },
    ),

  'POST /like_comment': async (_q, b) =>
    call('/aweme/v1/web/comment/digg/', { cid: b.cid, type: b.like ? 1 : 0 }, { method: 'POST' }),

  'POST /report': async (_q, b) =>
    call('/aweme/v1/web/commit/report/', { object_id: b.object_id, reason: b.reason }, { method: 'POST' }),

  'POST /dislike': async (_q, b) =>
    call('/aweme/v1/web/commit/item/dislike/', { aweme_id: b.aweme_id }, { method: 'POST' }),

  'POST /comment/delete': async (_q, b) =>
    call('/aweme/v1/web/comment/delete/', { aweme_id: b.aweme_id, cid: b.cid }, { method: 'POST' }),

  // 开放平台发布：body 直接是视频字节，文件名放 x-file-name，文案放 ?text=
  'POST /dop/publish': async (q, _b, rawBuf, headers) => {
    try {
      const fileName = headers['x-file-name'] || 'video.mp4';
      const tmp = path.join(PROFILE_DIR, `upload-${Date.now()}.mp4`);
      fs.mkdirSync(PROFILE_DIR, { recursive: true });
      fs.writeFileSync(tmp, rawBuf);
      try {
        const result = await dop.publishFile(tmp, q.text || '', fileName);
        return { status_code: 0, data: { item_id: result.item_id, video_id: result.video_id } };
      } finally {
        fs.unlinkSync(tmp);
      }
    } catch (e) {
      return { status_code: 1, error: String(e) };
    }
  },

  'POST /publish': async () => ({
    status_code: 1,
    error: '桥暂不支持发布：上传要过 TOS 分片和审核，建议直接用官方端发',
  }),

  // ---------- 抖音开放平台（正规路线） ----------
  'GET /dop/url': async () => {
    try {
      return { status_code: 0, data: { url: dop.authUrl() } };
    } catch (e) {
      return { status_code: 1, error: String(e) };
    }
  },

  'GET /dop/exchange': async (q) => {
    try {
      const t = await dop.exchange(q.code);
      return { status_code: 0, data: { open_id: t.open_id, scope: t.scope } };
    } catch (e) {
      return { status_code: 1, error: String(e) };
    }
  },

  'GET /dop/me': async () => {
    try {
      return { status_code: 0, data: await dop.me() };
    } catch (e) {
      return { status_code: 1, error: String(e) };
    }
  },

  'GET /dop/videos': async (q) => {
    try {
      return { status_code: 0, data: await dop.videoList(q.cursor || 0, q.count || 20) };
    } catch (e) {
      return { status_code: 1, error: String(e) };
    }
  },

  'GET /dop/fans': async (q) => {
    try {
      return { status_code: 0, data: await dop.fansList(q.cursor || 0, q.count || 20) };
    } catch (e) {
      return { status_code: 1, error: String(e) };
    }
  },

  'POST /message': async (_q, b) =>
    call(
      '/aweme/v1/web/im/message/send/',
      { conversation_id: b.session_id, content: b.text, message_type: 7 },
      { method: 'POST' },
    ),
};

const server = http.createServer(async (req, res) => {
  const u = new URL(req.url, `http://127.0.0.1:${PORT}`);
  const key = `${req.method} ${u.pathname}`;
  const handler = routes[key];

  res.setHeader('Access-Control-Allow-Origin', '*');
  res.setHeader('Access-Control-Allow-Headers', '*');
  res.setHeader('Access-Control-Allow-Methods', 'GET,POST,OPTIONS');
  res.setHeader('Content-Type', 'application/json; charset=utf-8');

  if (req.method === 'OPTIONS') return res.end('{}');
  if (!handler) {
    res.statusCode = 404;
    return res.end(JSON.stringify({ status_code: 404, error: `没有这个接口: ${key}` }));
  }

  let body = {};
  let rawBuf = Buffer.alloc(0);
  if (req.method === 'POST') {
    const chunks = [];
    for await (const c of req) chunks.push(c);
    rawBuf = Buffer.concat(chunks);
    const isJson = (req.headers['content-type'] || '').includes('json');
    const raw = rawBuf.toString();
    if (isJson || raw.startsWith('{') || raw.startsWith('[')) {
      try {
        body = raw ? JSON.parse(raw) : {};
      } catch {
        body = {};
      }
    } else if (raw && !req.headers['content-type']?.includes('octet-stream')) {
      body = Object.fromEntries(new URLSearchParams(raw));
    }
  }

  try {
    const out = await handler(
      Object.fromEntries(u.searchParams),
      body,
      rawBuf,
      req.headers,
    );
    res.end(JSON.stringify(out));
  } catch (e) {
    res.statusCode = 500;
    res.end(JSON.stringify({ status_code: 500, error: String(e) }));
  }
});

boot()
  .catch((e) => console.error('[bridge] 启动失败:', e))
  .finally(() => {
    server.listen(PORT, '0.0.0.0', () => {
      console.log(`[bridge] http://0.0.0.0:${PORT}  健康检查 /health`);
    });
  });
