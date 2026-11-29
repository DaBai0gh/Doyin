# 抖影 · 第三方抖音客户端（Flutter）

> 本轮更新：换成「墨影」主题、接上真实接口（bridge 模式）、补齐编辑资料 / 粉丝关注列表 /
> 草稿箱 / 观看历史 / 扫一扫等入口。详见文末「更新记录」。

一个把「抖音能干的事」搬到第三方客户端里的工程：竖屏沉浸信息流、关注/推荐双流、
评论区、私信、搜索热榜、个人主页、发布。UI 参照抖音（黑底 + 红青双色 + 整屏滑动），
交互上做了几处体验优化（见下）。

> 代码是完整可编译工程，数据源分两套：`mock`（离线，开箱即跑）和 `live`（真实接口，
> 需要自备签名服务，见 `docs/SIGNING.md`）。默认 `mock`。

---

## 一、怎么跑起来

```bash
# 1. 补齐原生工程（只补缺失文件，不会覆盖 lib/ 与 pubspec.yaml）
flutter create . --platforms=android --project-name douying

# 2. 拉依赖
flutter pub get

# 3. 直接跑
flutter run

# 4. 出包
flutter build apk --release
```

环境要求：Flutter ≥ 3.22，Dart ≥ 3.4，Android SDK 34，JDK 17。

**手上没有电脑/环境？** 把整个目录推到 GitHub，把 `docs/ci/build-apk.yml` 复制到
`.github/workflows/build-apk.yml`，push 后 Actions 会自动出 release APK，在 Artifacts 里下载即可。

产物在 `build/app/outputs/flutter-apk/app-release.apk`。

> 本仓库自带了 `android/` 的 manifest、build.gradle、MainActivity，
> 但 `gradle-wrapper.jar` 这类二进制需要第 1 步生成，所以别跳过 `flutter create`。

### 质量状态

- `dart analyze`（全工程）：**0 error / 0 warning**，剩余为风格类 info。
- 全部 42 个 Dart 文件、约 6800 行，已用 Flutter 框架源码做过真实类型解析验证。
- 运行时行为未在真机验证（本机是 ARM proot，跑不了 x64 的 Flutter 工具链），
  首次 `flutter run` 若有细节问题，多半在原生壳或视频源可达性上。

---

## 二、已经做完的功能

| 模块 | 说明 |
|---|---|
| 首页信息流 | 关注 / 推荐双流，竖向整屏滑动，无限续页，去重 |
| 播放器 | `video_player` + 播放器池（最多 3 个存活），相邻页预加载，滑走即释放 |
| 手势 | 单击暂停/继续、双击点赞（红心爆开）、长按 2× 倍速、右滑进作者主页、底部拖拽进度 |
| 互动 | 点赞 / 收藏 / 关注 / 分享面板 / 不感兴趣，全部乐观更新 + 失败回滚 |
| 评论区 | 半屏抽屉、一级+二级评论、展开回复、发评论、回复某人、评论点赞 |
| 搜索 | 搜索历史、联想词、抖音热榜（名次配色/热标）、结果分「视频/用户」双 Tab |
| 消息 | 私信会话列表（未读角标）、通知流（赞/评论/@/关注/系统）、新关注列表 |
| 私信 | 气泡对话、时间分组、3 秒轻量轮询收消息 |
| 个人主页 | 沉浸式头图、关注按钮、数据、作品/私密/喜欢/收藏四 Tab、九宫格、下拉刷新 |
| 发布 | 选素材、文案、话题标签、仅自己可见、发布流程 |
| 侧边栏 | 消息/收藏/历史/钱包/订单/小程序/创作者中心/设置 |
| 主题 | 抖音配色、深色沉浸、SnackBar/底部弹层统一风格 |

## 三、和原版不一样的地方

- 播放器只留 3 个，滑走就释放，刷久了不烫。
- 点赞/收藏/关注先改界面再发请求，失败自动退回。
- 收藏和点赞分开，误触少。
- 进度条手势区加宽到 16px。
- 不感兴趣会立刻从流里拿掉。
- 封面、头像、视频都有加载失败兜底，弱网不白屏。

## 四、目录结构

```
lib/
├── main.dart                 入口
├── app.dart                  Provider 装配 + MaterialApp
├── core/                     常量、环境、主题、格式化
├── data/
│   ├── models/               User / Video / Comment / Message / Search
│   ├── api/douyin_api.dart   数据源统一抽象
│   ├── api/mock_douyin_api.dart   离线实现（写操作真实生效）
│   ├── api/http_douyin_api.dart   真实接口实现（协议集中在这一个文件）
│   └── api/signer.dart       签名抽象 + 自建签名服务客户端
├── state/                    ChangeNotifier 状态层 + 播放器池
├── features/                 按页面分模块
└── widgets/                  通用组件（头像/封面/跑马灯/空态）
```

改数据源只动 `lib/app.dart` 的 `buildApi()`；抖音改字段只动 `http_douyin_api.dart`。

## 五、接真实抖音接口（bridge 模式）

本机实测结论：**热榜不需要签名就能拿**，但 feed / 详情 / 评论 / 点赞全部被抖音的
Argus 拦（`Blocked by ArgusSecurityPlugin Uifid Not Found`），因为机房 IP + 没有 UIFID。
所以客户端做了第三种数据源 `RunMode.bridge`：

```
Flutter App  ──HTTP JSON──▶  tools/douyin-bridge（跑在你自己的电脑上）
                                   │ playwright 打开 douyin.com，扫码登录一次
                                   ▼
                             抖音 Web 接口（页面上下文自动补 a_bogus/msToken）
```

```bash
cd tools/douyin-bridge
npm i -D playwright && npx playwright install chromium
npm run check     # 体检：先看这台机器/这条网络哪些接口通，再决定怎么接
npm run up        # 一键：开浏览器等你扫码 → 自动存登录态 → 起服务（:8080）
```

`npm run check` 会输出一张表：Node 版本、playwright、登录态、免签名接口（热榜/分享页）、
需要登录的接口、开放平台授权状态、桥服务是否在跑。`npm test` 跑桥的离线单测。

App 里把 `lib/core/env.dart` 改为：

```dart
static const RunMode mode = RunMode.bridge;
static const String bridgeBaseUrl = 'http://192.168.x.x:8080'; // 你电脑的局域网 IP
```

桥暴露的接口（点赞 / 评论 / 收藏 / 关注 / 播放地址 / 私信……）在
`tools/douyin-bridge/README.md` 里列全了，字段映射在 `lib/data/api/douyin_raw.dart`。

## 六、开放平台（正规发布路线）

刷视频走 web 逆向那条（bridge 页面上下文 + cookie），**发**视频走官方开放平台：

```bash
# tools/douyin-bridge/.env
DOUYIN_CLIENT_KEY=awxxxx
DOUYIN_CLIENT_SECRET=xxxx
DOUYIN_REDIRECT_URI=http://127.0.0.1:8080/dop/callback
DOUYIN_SCOPE=user_info,video.create,video.list,video.data,fans.list
```

App 侧边栏「开放平台授权」→ 复制授权链接 → 浏览器授权 → 粘 code → 完成。
之后发布页选的视频会真的传上去并创建作品。细节见 `docs/OPENAPI.md`。

## 七、还没做的（明确占位）

- 相机拍摄 / 相册选择（发布页目前用示例素材，接 `image_picker` + `camera` 即可）
- 视频下载、合拍、剪同款、直播、商城
- 长连接私信（现在是轮询）、推送
- 本地缓存持久化（观看历史、草稿）

详见 `docs/FEATURES.md` 的能力对照表和 `docs/SIGNING.md` 的接口接入说明。


---

## 更新记录

**v1.4**

- 删掉全部示例数据，只走真实抖音（bridge）。没有桥就空着，不给你看假视频。
- App 内网页登录：侧边栏/设置里点「登录抖音」，WebView 里扫码或手机号登录，cookie 自动推给桥。
- 头像、封面带 Referer 请求抖音图床；作者昵称去掉 @ 前缀。
- 底栏换成液态玻璃：四个 tab 靠左，发布键靠右，红青双层辉光。

**v1.3**

- 配色、图标、底栏、互动栏全部按抖音原版重做（纯黑 + #FE2C55 + #25F4EE）。
- 开放平台 Android SDK 这条路放弃：个人开发者认证只放小游戏，不给移动应用。发布继续走 web 桥 + 服务端 OpenAPI。
- 注释和文档删掉一堆废话。

**v1.1 · 2026-11-29**

- **换肤**：新主题「墨影」——深墨绿底（#0E1311）+ 薄荷绿主色（#3DDC97）+ 琥珀强调
  （#F2C14E），玻璃质感圆钮、悬浮胶囊底栏、22px 弹层圆角。旧配色保留为
  `AppColors.douyinRed/douyinCyan` 别名，想切回去只改一个文件。
- **真实接口**：新增 `RunMode.bridge` + `BridgeDouyinApi` + `douyin_raw.dart` 字段映射，
  配套 `tools/douyin-bridge`（Node + playwright）桥接服务。
- **补齐功能**：编辑资料、粉丝/关注列表、草稿箱、观看历史、分享复制链接、
  直播/商城/扫一扫占位页（含接入说明）。
- 质量：`dart analyze` 仍为 **0 error / 0 warning**。

**v1.2**

- 发布页接真相机/相册（`image_picker`）：相册选视频 / 直接拍摄 → 本地预览 →
  文案话题 → 发布或存草稿。
- 一键登录：`npm run up` = 打开浏览器等你扫码 + 自动检测登录态 + 存 cookie + 起服务。
- 开放平台接入：`tools/douyin-bridge/src/dop.mjs`（OAuth、上传、发布、列表、粉丝），
  Flutter 侧 `BridgeDouyinApi.publish` 走 `/dop/publish` 真发布，授权页 `DopPage`。
