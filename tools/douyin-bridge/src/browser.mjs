// 可选依赖：装了 playwright 就用真浏览器上下文（签名最稳），
// 没装就用纯 HTTP + cookie 模式。
let chromium = null;
try {
  ({ chromium } = await import('playwright'));
} catch {
  // 没装 playwright，走 cookie 模式
}

const UA =
  'Mozilla/5.0 (Linux; Android 13; Pixel 7) AppleWebKit/537.36 ' +
  '(KHTML, like Gecko) Chrome/120.0.0.0 Mobile Safari/537.36';

export const hasBrowser = !!chromium;
export const PROFILE_DIR =
  process.env.DOUYING_PROFILE_DIR || new URL('../.profile', import.meta.url).pathname;

/** cookie 罐：两种模式共用 */
export class CookieJar {
  constructor() {
    this.map = new Map();
  }
  load(str) {
    if (!str) return this;
    for (const part of str.split(';')) {
      const i = part.indexOf('=');
      if (i < 0) continue;
      this.map.set(part.slice(0, i).trim(), part.slice(i + 1).trim());
    }
    return this;
  }
  set(k, v) {
    this.map.set(k, v);
    return this;
  }
  get header() {
    return [...this.map.entries()].map(([k, v]) => `${k}=${v}`).join('; ');
  }
  toObject() {
    return Object.fromEntries(this.map);
  }
}

export function baseHeaders(jar) {
  return {
    'User-Agent': UA,
    Referer: 'https://www.douyin.com/',
    'Accept-Language': 'zh-CN,zh;q=0.9',
    Cookie: jar.header,
  };
}

/**
 * 浏览器模式：持久化用户目录，扫码登录一次，之后复用登录态。
 * 所有请求都在 douyin.com 的页面上下文里发，页面自带的拦截器会补签名。
 */
export class BrowserSession {
  constructor({ headless = true } = {}) {
    this.headless = headless;
    this.browser = null;
    this.page = null;
  }

  async boot() {
    if (!hasBrowser) throw new Error('未安装 playwright：npm i -D playwright && npx playwright install chromium');
    this.browser = await chromium.launchPersistentContext(PROFILE_DIR, {
      headless: this.headless,
      userAgent: UA,
      viewport: { width: 430, height: 932 },
      locale: 'zh-CN',
    });
    const pages = this.browser.pages();
    this.page = pages.length ? pages[0] : await this.browser.newPage();
    await this.page.goto('https://www.douyin.com/', {
      waitUntil: 'domcontentloaded',
      timeout: 60000,
    });
    return this;
  }

  /** 把 App 里登录拿到的 cookie 塞进浏览器，之后的页面请求就带登录态了 */
  async applyCookies(cookieStr) {
    const list = cookieStr
      .split(';')
      .map((s) => s.trim())
      .filter(Boolean)
      .map((kv) => {
        const i = kv.indexOf('=');
        return {
          name: kv.slice(0, i),
          value: kv.slice(i + 1),
          domain: '.douyin.com',
          path: '/',
        };
      });
    if (!list.length) return 0;
    await this.browser.addCookies(list);
    await this.page.reload({ waitUntil: 'domcontentloaded' }).catch(() => {});
    return list.length;
  }

  async cookies() {
    const list = await this.browser.cookies('https://www.douyin.com');
    return Object.fromEntries(list.map((c) => [c.name, c.value]));
  }

  /**
   * 在页面里 fetch，抖音前端拦截器会补 a_bogus / msToken / UIFID。
   * 注意：写操作（点赞/评论/关注）必须走这条路径才稳。
   */
  async request(path, params = {}, { method = 'GET' } = {}) {
    const qs = new URLSearchParams({
      device_platform: 'webapp',
      aid: '6383',
      channel: 'channel_pc_web',
      pc_client_type: '1',
      version_code: '170400',
      version_name: '17.4.0',
      cookie_enabled: 'true',
      platform: 'PC',
      browser_language: 'zh-CN',
      browser_platform: 'Mac',
      browser_name: 'Chrome',
      browser_version: '120.0.0.0',
      ...Object.fromEntries(
        Object.entries(params).filter(([, v]) => v !== undefined && v !== null && v !== ''),
      ),
    });

    return this.page.evaluate(
      async ({ url, method }) => {
        const res = await fetch(url, {
          method,
          credentials: 'include',
          headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
        });
        const text = await res.text();
        try {
          return JSON.parse(text);
        } catch {
          return { status_code: res.status, _raw: text.slice(0, 400) };
        }
      },
      { url: `https://www.douyin.com${path}?${qs.toString()}`, method },
    );
  }
}

/** 纯 HTTP 模式：只带 cookie，不保证签名（能过一部分接口） */
export function httpRequest(jar) {
  return async (path, params = {}, { method = 'GET', body } = {}) => {
    const qs = new URLSearchParams({
      device_platform: 'webapp',
      aid: '6383',
      channel: 'channel_pc_web',
      version_code: '170400',
      ...Object.fromEntries(
        Object.entries(params).filter(([, v]) => v !== undefined && v !== null && v !== ''),
      ),
    });
    const url = `https://www.douyin.com${path}?${qs.toString()}`;
    const res = await fetch(url, {
      method,
      headers: {
        ...baseHeaders(jar),
        ...(body ? { 'Content-Type': 'application/x-www-form-urlencoded' } : {}),
      },
      body: body ? new URLSearchParams(body).toString() : undefined,
    });
    const text = await res.text();
    try {
      return JSON.parse(text);
    } catch {
      return { status_code: res.status, _raw: text.slice(0, 400) };
    }
  };
}

/** 分享页解析：不需要签名就能拿到播放地址（已验证可用） */
export async function parseSharePage(awemeId) {
  const url = `https://www.iesdouyin.com/share/video/${awemeId}/`;
  const res = await fetch(url, {
    headers: { 'User-Agent': UA, Referer: 'https://www.douyin.com/' },
  });
  const html = await res.text();
  const m = html.match(/window\._ROUTER_DATA\s*=\s*(\{[\s\S]*?\})<\/script>/);
  if (!m) return null;
  try {
    const data = JSON.parse(m[1]);
    const loader = data.loaderData || {};
    const item =
      loader.video_(id)?.videoInfoRes?.item_list?.[0] ||
      Object.values(loader)
        .map((v) => v?.videoInfoRes?.item_list?.[0])
        .find(Boolean);
    if (!item) return null;
    const play = item.video?.play_addr?.url_list || [];
    return {
      aweme_id: item.aweme_id,
      desc: item.desc,
      cover: item.video?.cover?.url_list?.[0],
      play_url: (play[0] || '').replace('playwm', 'play'),
      duration: item.video?.duration,
      author: {
        uid: item.author?.sec_uid,
        nickname: item.author?.nickname,
        avatar: item.author?.avatar_thumb?.url_list?.[0],
      },
      statistics: item.statistics,
      music_title: item.music?.title,
    };
  } catch {
    return null;
  }
}
