# live 模式：签名与接入

`mock` 模式不联网。要接真实数据，只有一道门槛：**接口签名**。

抖音 Web/APP 接口会校验 `a_bogus`（早期 `X-Bogus`）、`msToken`、`ttwid`、`s_v_web_id`、
`verifyFp`、会话 `Cookie`（`sessionid` / `sid_tt`）。这些值由端上算法生成，
随版本变化，硬编码在客户端里必然过期。

所以工程把签名抽成 `Signer`（`lib/data/api/signer.dart`），提供两种实现：

## 方案 A：自建签名服务（推荐）

客户端只发「路径 + 参数」，服务端补齐签名，算法改了只更新服务端。

```
POST {signBaseUrl}/sign
{
  "path": "/aweme/v1/web/tab/feed/",
  "query": { "count": 10, ... },
  "device_id": "douying-device",
  "cookie": { "sessionid": "..." }
}
→
{
  "query": { "a_bogus": "...", "msToken": "...", "verifyFp": "..." },
  "headers": { "Cookie": "ttwid=...; sessionid=...", "Referer": "..." }
}
```

最小服务端骨架（Node，示意）：

```js
import express from 'express';
import { signAbogus } from './abogus.js';   // 算法实现放这里

const app = express();
app.use(express.json());

app.post('/sign', (req, res) => {
  const { path, query, cookie = {} } = req.body;
  const msToken = randomHex(107);
  const payload = { ...query, msToken, verifyFp: cookie.verifyFp || 'verify_xxx' };
  const a_bogus = signAbogus(payload, uaOf(cookie));
  res.json({
    query: { ...payload, a_bogus },
    headers: {
      'Cookie': Object.entries(cookie).map(([k, v]) => `${k}=${v}`).join('; '),
      'Referer': 'https://www.douyin.com/',
    },
  });
});

app.listen(8080);
```

再回到客户端把 `lib/core/env.dart` 改成：

```dart
static const RunMode mode = RunMode.live;
static const String signBaseUrl = 'http://你的服务器:8080';
```

## 方案 B：端内取 Cookie

用 WebView 打开 `https://www.douyin.com` 让用户扫码/登录，把 Cookie 抓出来：

```dart
// webview_flutter 里
final cookies = await CookieManager().getCookies(url: 'https://www.douyin.com');
final map = { for (final c in cookies) c.name: c.value ?? '' };
final api = HttpDouyinApi(signer: HostedSigner(...), cookies: map);
```

`ttwid` / `sessionid` 有了，再叠加方案 A 的 `a_bogus` 就能通大部分读接口。
写操作（点赞/评论/发布）风控更严，通常还要 `X-Secsdk-Csrf-Token`、设备指纹，
建议只在内测设备上用。

## 注意

- 接口与字段随抖音发版变动，`http_douyin_api.dart` 就是收敛点，改这一个文件。
- 高频请求会触发风控，客户端已内置：单页 10 条、预加载 1 页、不轮询信息流。
- `Env.mobileUa` 与签名服务里的 UA 必须一致，否则签名校验不过。
