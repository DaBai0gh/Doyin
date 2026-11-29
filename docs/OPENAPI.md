# 抖音开放平台（DOP）接入说明

> 官方文档：https://developer.open-douyin.com/docs/resource/zh-CN/dop/develop/openapi/list
> 本文只记录**本项目实际用到**的那部分，参数以官方文档为准。

## 为什么要有这条线

Web 逆向那条线（`/aweme/v1/web/*` + a_bogus）只能"看"，想**发**视频就要过 TOS 上传、
审核、风控，几乎走不通。开放平台这条路是官方给的：有 client_key/client_secret + 用户授权，
就能合法上传发布、读自己的数据。

两条线在客户端里并存：

| 能力 | 走哪条 |
|---|---|
| 刷推荐流、看视频、评论、点赞 | web 逆向（bridge 的页面上下午文） |
| 上传发布自己的作品、读自己的数据/粉丝 | 开放平台（不需要 a_bogus） |

## 准备

1. 在 [开放平台](https://developer.open-douyin.com/) 创建「网站/移动应用」，拿到
   `client_key`、`client_secret`，并勾选需要的权限（scope）。
2. 在 `tools/douyin-bridge/.env` 里填：

```bash
DOUYIN_CLIENT_KEY=awxxxxxxxxxxxx
DOUYIN_CLIENT_SECRET=xxxxxxxxxxxxxxxx
DOUYIN_REDIRECT_URI=http://127.0.0.1:8080/dop/callback
DOUYIN_SCOPE=user_info,video.create,video.list,video.data,video.delete,fans.list
```

3. `npm start`，浏览器打开 `http://127.0.0.1:8080/dop/url` 拿授权地址 →
   在 App 侧边栏「开放平台授权」里也能复制 → 用浏览器打开 → 确认授权 →
   把回调地址里的 `code` 粘回 App（或 `curl "localhost:8080/dop/exchange?code=xxx"`）。

## 用到的接口

| 用途 | 接口 |
|---|---|
| 授权页 | `https://open.douyin.com/platform/oauth/connect/` |
| code 换 token | `POST https://open.douyin.com/oauth/access_token/` ✅ 已在文档页确认路径 |
| 刷新 token | `POST https://open.douyin.com/oauth/refresh_token/` |
| 用户信息 | `GET /api/douyin/v1/user/user_info/` |
| 上传视频 | `POST /api/douyin/v1/video/upload_video/`（multipart，字段名 `video`） |
| 创建作品 | `POST /api/douyin/v1/video/create_video/`（`video_id` + `text`） |
| 视频列表 | `GET /api/douyin/v1/video/video_list/` |
| 视频数据 | `POST /api/douyin/v1/video/video_data/`（`item_ids`） |
| 删除视频 | `POST /api/douyin/v1/video/delete_video/` |
| 粉丝列表 | `GET /api/douyin/v1/user/fans_list/` |
| 关注列表 | `GET /api/douyin/v1/user/following_list/` |

公共 query：`open_id` + `access_token`。错误看 `extra.error_code` / `extra.description`。

## 桥里对应的方法

| 桥接口 | 做什么 |
|---|---|
| `GET /dop/url` | 生成授权链接 |
| `GET /dop/exchange?code=` | 换 token 并落盘到 `.profile/dop-token.json` |
| `GET /dop/me` | 当前授权用户 |
| `POST /dop/publish?text=` + 原始视频字节 | 上传 → 创建作品 → 返回 `item_id` |
| `GET /dop/videos` | 我的作品列表 |
| `GET /dop/fans` | 粉丝列表 |

App 侧：发布页选好视频点「发布」→ `BridgeDouyinApi.publish` 把字节 POST 到
`/dop/publish`，桥负责上传和创建。token 过期自动 refresh（`dop.mjs` 的 `ensureToken`）。

## 注意

- 上传有大小和时长限制，超过要走 `upload_video_chunk` 分片（本项目先用 `upload_video`，
  手机上拍的短视频够用）。
- `scope` 必须和应用后台勾选的权限一致，否则接口返回权限错误。
- 发布内容要过抖音审核，接口返回成功 ≠ 已公开可见。
- 开放平台文档是 JS 渲染的，本文路径除 `oauth/access_token/` 外均按公开接口惯例书写，
  若报 404 请对照官方文档页核对一次。
