# douyin-bridge · 抖影的数据桥

把抖音 Web 接口包成干净的 JSON，客户端只认这套 API。**在你自己的网络里跑**（机房 IP 会被 Argus 拦）。

## 跑起来

```bash
cd tools/douyin-bridge
npm i -D playwright && npx playwright install chromium   # 可选但强烈建议
npm run login      # 打开浏览器，扫码登录抖音，回车保存登录态
npm start          # 起服务，默认 http://0.0.0.0:8080
curl localhost:8080/health
```

然后把 App 的 `lib/core/env.dart` 改成：

```dart
static const RunMode mode = RunMode.bridge;
static const String bridgeBaseUrl = 'http://你的电脑IP:8080';
```

手机和电脑连同一个 Wi-Fi 即可。

## 两种模式

| 模式 | 条件 | 说明 |
|---|---|---|
| 浏览器上下文（推荐） | 装了 playwright | 请求在 douyin.com 页面里发出，前端拦截器自动补 `a_bogus`/`msToken`/UIFID。**写操作只有这条路稳。** |
| 纯 HTTP | 没装 playwright，或放 `cookies.txt` 到 `.profile/` | 只带 cookie。热榜、部分读接口能过，点赞/评论大概率被风控。 |

## 接口

| 方法 | 路径 | 说明 |
|---|---|---|
| GET | `/health` | 健康检查（有没有浏览器、cookie 数量） |
| GET | `/hot` | 抖音热榜 |
| GET | `/feed?count=10&cursor=` | 推荐流 |
| GET | `/following?cursor=` | 关注流 |
| GET | `/detail?aweme_id=` | 视频详情（带分享页兜底，能拿播放地址） |
| GET | `/comments?aweme_id=&cursor=` | 一级评论 |
| GET | `/replies?aweme_id=&comment_id=` | 二级评论 |
| GET | `/search?keyword=&type=video\|user` | 搜索 |
| GET | `/suggest?keyword=` | 联想词 |
| GET | `/user?sec_uid=` | 用户主页 |
| GET | `/user/videos?sec_uid=&tab=post\|liked\|collect` | 用户作品 |
| GET | `/me` | 当前登录用户 |
| GET | `/conversations` / `/messages?session_id=` | 私信 |
| GET | `/notifications` | 通知 |
| POST | `/like` `{aweme_id, like}` | 点赞 |
| POST | `/collect` `{aweme_id, collect}` | 收藏 |
| POST | `/follow` `{uid, sec_uid, follow}` | 关注 |
| POST | `/comment` `{aweme_id, text, reply_id}` | 发评论 |
| POST | `/message` `{session_id, text}` | 发私信 |

统一返回 `{status_code: 0, data: ...}`。

## 实测情况（我这边机房 IP 的结果）

| 接口 | 结果 |
|---|---|
| `/hot`（热榜） | ✅ 直连可用，不需要签名 |
| iesdouyin 分享页解析 | ✅ 200，能拿到播放地址（`parseSharePage`） |
| `/feed` `/detail` `/comments` 等 | ⛔ 返回空 / `Blocked by ArgusSecurityPlugin Uifid Not Found` |
| 点赞/评论/关注 | ⛔ 同上（需要登录态 + 签名） |

结论：**读接口靠 cookie + 浏览器上下文就能通，写接口必须登录态 + 同源签名**。
你同城宽带 + 扫码登录后，浏览器模式基本全通；机房/云服务器 IP 会被直接打回。
