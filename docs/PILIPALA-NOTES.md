# 哔哩哔哩第三方客户端源码调研：pilipala / PiliPlus

调研对象：
- `/tmp/pp/pilipala-1.0.27.0402`（下称 **pilipala**）
- `/tmp/pp2/PiliPlus-2.2.1`（下称 **PiliPlus**）

只写实际读到的内容；没读到的会明说「未验证」。所有引用都是 `路径:行号`，路径相对各自仓库根目录。

---

## 1. 登录：cookie / access_key 是怎么拿到的

### 1.1 先说结论

两家**都没有**「WebView 里注入 JS 去读 cookie」这种做法：

- pilipala 的登录是**纯接口登录**（验证码 / 密码 / 二维码轮询），WebView 只作为「通用浏览器」承接第三方登录跳转；
- PiliPlus 的登录是**TV 端扫码**（auth_code + 轮询），WebView 只用来**把已有 cookie 回写进浏览器内核**。

所以「注入脚本」这一项，两边都查不到实现，`grep -rn "injectJavascript\|UserScript" lib` 无命中。

### 1.2 pilipala

**接口登录入口**（`lib/http/login.dart`）

| 行号 | 内容 |
|---|---|
| `lib/http/login.dart:13` | `queryCaptcha()` 取极验验证码 |
| `lib/http/login.dart:53` | `sendWebSmsCode()` 发短信，`source: main_web` |
| `lib/http/login.dart:86` | `loginInByWebSmsCode()` 短信登录，`source: main_mini`、`go_url: HttpString.baseUrl` |
| `lib/http/login.dart:207` | `loginInByWebPwd()` 密码登录（`source: main-fe-header`） |
| `lib/http/login.dart:255` | `getWebQrcode()` 取二维码 |
| `lib/http/login.dart:268` | `queryWebQrcodeStatus(qrcodeKey)` 轮询扫码状态 |

**设备指纹**：`lib/http/login.dart:156-170` 的 `buvid()`——6 段随机字节拼 `:` 再 md5，取第 2/12/22 位拼成 `XY...`。

**WebView 只做中转**（`lib/pages/webview/controller.dart`）

- `:24-27` 当 `type == 'login'` 时先 `clearCache()` / `clearLocalStorage()` / `clearCookies()`——保证扫码页是干净会话；
- `:42-43` `setUserAgent(...)` + `JavaScriptMode.unrestricted`（放开 JS 是为了让 B 站自己的页面能跑，不是我们注入）；
- `:66-77` `onUrlChange` 里判断跳转目标：命中 `https://passport.bilibili.com/web/sso/exchange_cookie` 或 `https://m.bilibili.com/` 就调用 `LoginUtils.confirmLogin`；
- `:87` 最后 `loadRequest(url.startsWith('http') ? url : 'https://$url')`。

**cookie 落地**（`lib/utils/cookie.dart:8-23`，`SetCookie.onSet()`）

1. `WebviewCookieManager().getCookies(HttpString.baseUrl)` 读 `https://www.bilibili.com` 的 cookie；
2. 写进 `Request.cookieJar`（`PersistCookieJar`）；
3. 再对 `apiBaseUrl`（`https://api.bilibili.com`）和 `tUrl`（`https://api.vc.bilibili.com`）各做一遍；
4. 把 cookie 拼成 `name=value; name=value` 塞进 `Request.dio.options.headers['cookie']`。

**持久化与启动恢复**（`lib/http/init.dart:34-76`）

- `:38-43` `PersistCookieJar(ignoreExpires: true, storage: FileStorage(cookiePath))`——**过期也保留**，避免一觉醒来掉登录；
- `:44` `dio.interceptors.add(CookieManager(cookieJar))`；
- `:48-58` 若本地缓存里有 `mid`，但 `tUrl` 域没有 cookie，就主动请求一次 `tUrl` 把 cookie 激活；
- `:71-75` 启动时把 cookie 串写进 header。

**取 csrf / buvid**

- `lib/http/init.dart:79-87` 从 `bili_jct` 取 csrf；
- `lib/http/init.dart:89-111` 从 `buvid3` 取，取不到回落 `/x/frontend/finger/spi` 的 `b_3`。

**失效重登**

- `lib/utils/login.dart:67-82` `confirmLogin()`：先 `SetCookie.onSet()`，再 `UserHttp.userInfo()` 校验 `isLogin`，成功才写 `userInfoCache`；
- 失败分支在 PiliPlus 更完整（见下），pilipala 这里只弹 toast。

### 1.3 PiliPlus

**TV 扫码登录**（`lib/http/login.dart`）

- `:35-57` `getHDcode()`：`platform=android`、`mobi_app=android_hd`，返回 `auth_code` 和二维码 `url`；
- `:62-71` `codePoll(authCode)`：轮询拿结果；
- 端点定义在 `lib/http/api.dart:619-628`：`qrcode/confirm`、`qrcode/auth_code`、`qrcode/poll`。

**access_key 的使用**：`lib/http/login.dart:539` 调 `loginDevices` 时把 `access_key: account.accessKey` 塞进参数，再 `AppSign.appSign(params)` 签名（签名实现在 `lib/utils/utils.dart:363-376`：参数按 `&` 排序后拼 `appsec` 再 md5）。

**cookie 双向同步**（`lib/utils/login_utils.dart`）

- `:24-43` `setWebCookie()`：把 `cookieJar.toList()` 逐条写进 `flutter_inappwebview` 的 `CookieManager.setCookie(domain/name/value/path/secure/httpOnly)`；
- `:46-78` `onLoginMain()`：`UserHttp.userInfo()` 成功 → `setWebCookie()` → 更新 `AccountService.isLogin` → 落 `GStorage.userInfo`；失败且错误是「账号未登录」时 `Accounts.deleteAll` 并提示；
- `:80-95` `onLogoutMain()`：清 WebView cookie + 删 `userInfoCache`。

**设备指纹**：`lib/utils/login_utils.dart:97-109` `generateBuvid()`（16 随机字节 md5 取位）；`:111-136` `genDeviceId()`（16 随机 + BCD 时间 + 8 随机，末尾 1 字节校验和）。

### 1.4 我们能怎么用

1. **抖音必须走 WebView**（app 端接口要 X-Gorgon，见前几轮结论），所以真正可抄的是 pilipala 的 `SetCookie.onSet()` 三域抓取 + `PersistCookieJar(ignoreExpires: true)`；
2. 「登录后校验一次 `userInfo` 再落盘」这个顺序值得抄——我们现在是拿到 `sessionid` 就标记登录，应该在落盘前打一次 `profile/self`，失败就当没登录；
3. PiliPlus 的 `onLogoutMain` 把「清 WebView cookie」和「清本地缓存」一起做，我们现在退出登录只清了内存，**建议照抄**。

---

## 2. 图标来源

### 2.1 pilipala

- 字体图标包：`pubspec.yaml:76-78` → `font_awesome_flutter: ^10.4.0`；另有 `cupertino_icons`（`pubspec.yaml:36`）。
- 自定义 SVG：整个 `assets/` 只有 **8 个 svg**，且都是插画类（`assets/images/error.svg`、`play.svg`、`dm.svg` 等），不是图标系统。
- `assets/fonts/` 只有 `Jura-Bold.ttf`、`fansCard.ttf`（主题/粉丝牌字体），**不是图标字体**。
- 结论：**没有自建图标体系，全量依赖 FA + Material Icons**。

### 2.2 PiliPlus

- `pubspec.yaml:112-114` `font_awesome_flutter`（git 源，fork 版）；`pubspec.yaml:131-133` `material_design_icons_flutter`（git 源）——两个都指到社区 fork，说明官方包缺图标。
- 自绘图标做成**字体**：`assets/fonts/custom_icon.ttf`，`pubspec.yaml:279-282` 注册 `family: custom_icon`，码位表在 `lib/common/widgets/custom_icon.dart:9-41`，共 **33 个 glyph**（`ai_circle`、`player_dm_tip_*`、`star_favorite_*` 等）。
- 许可证：`LICENSE:1` 是 **GNU GPL v3**。⚠️ 这意味着 **不能把这个 ttf 直接搬进我们的项目**（我们不是 GPL），只能照它的「自建字体图标」做法，自己用 Iconfont/Material Symbols 导一份。

### 2.3 想换同源图标怎么取

| 需求 | 做法 |
|---|---|
| 通用线性图标 | `font_awesome_flutter` / `material_design_icons_flutter` 直接 pub 依赖，许可证分别是 CC-BY 4.0 / Apache-2.0 |
| 品牌/自绘 | 阿里 Iconfont 或 Google Material Symbols 选好后导 SVG（`flutter_svg`），或按 PiliPlus 的方式导 ttf 自建 family |
| 我们现状 | 已用 IconPark 官方 SVG（Apache-2.0）本地打包 73 个，**建议保持**，不要切到 GPL 字体 |

---

## 3. 值得抄的交互 / 架构

| # | 位置 | 一句话 | 我们能怎么用 |
|---|---|---|---|
| 1 | `PiliPlus lib/plugin/pl_player/view/view.dart:1107-1122` | 双击按 1/4、3/4 切三区：左退 10s、中间暂停、右进 10s | 我们双击是「点赞」，可以改成：**双击左/右侧快进快退，双击中间点赞**，更贴 B 站/抖音混合习惯 |
| 2 | `PiliPlus .../view.dart:1178-1185` | 长按 300ms 进倍速，`onLongPressEnd` 和 `onLongPressCancel` **都**复位 | 我们已实现右侧长按 2×，但只有 `onLongPressEnd` 复位，**补 `onLongPressCancel`**（横滑抢手势时会漏） |
| 3 | `PiliPlus .../view.dart:1187-1198` | `_isPositionAllowed`：距四边 25px 内不响应手势 | 直接抄，解决「边缘误触触发暂停/倍速」 |
| 4 | `PiliPlus lib/common/widgets/gesture/player_gesture_recognizer.dart:5-30` | 给 recognizer 加 `isPosAllowed` 门控，`invokeCallback` 里直接 return null | 锁屏/弹幕编辑时禁手势的标准做法，比 `AbsorbPointer` 干净 |
| 5 | `PiliPlus .../view.dart:321-338` | `RawGestureDetector` 里统一注册 tap / doubleTap / scale 三个 recognizer | 我们现在用嵌套 `GestureDetector`，手势竞争多；换成 RawGestureDetector 更可控 |
| 6 | `pilipala lib/plugin/pl_player/view.dart:100-118` | 双击快进/退有独立按钮动画（`_mountSeekForwardButton`） | 我们双击点赞的心形动画同理，可复用这套「一次性挂载 + 自动卸载」写法 |
| 7 | `PiliPlus lib/utils/storage_pref.dart:857-867` | 缓冲参数**按倍速缩放**：`cache-secs = bufSec * playbackSpeed` | 我们 `video_player` 没有这层，但可以先做「倍速时提高预加载视频条数」 |
| 8 | `pilipala lib/common/widgets/http_error.dart:5-30` | 统一错误态：插画 + 文案 + 重试按钮，做成 Sliver 便于嵌列表 | 我们各页错误态现在各写各的，**抽一个 `ErrorSliver`** |
| 9 | `pilipala lib/common/widgets/no_data.dart:5-31` | 统一空态同上 | 同上，抽 `EmptySliver` |
| 10 | `pilipala lib/http/interceptor.dart:44-79` | 网络错误统一文案映射 + `SmartToastType.onlyRefresh` 去重 | 我们已经有中文映射，缺「同类错误去抖」，刷新失败会连弹 |
| 11 | `pilipala lib/http/init.dart:154-186` | 超时 12s、`validateStatus` 白名单（`constants.dart:10-42` 列了 30 个码） | 我们把 4xx 一律当异常，导致 412 风控没法单独处理；**建议抄白名单** |
| 12 | `pilipala lib/pages/video/detail/reply/controller.dart:33-50` | 评论排序枚举 `time/like`，标题「最新评论/最热评论」 | 我们评论区没有排序，直接加 |
| 13 | `pilipala lib/pages/setting/view.dart:22-64` | 设置一级页只有 6 个入口，各自跳子页 | 我们设置页平铺太多，建议收成同样结构 |
| 14 | `PiliPlus lib/pages/video/ai_conclusion/view.dart:26-90` | AI 总结面板：summary + outline（带时间戳跳转） | 我们要做的 AI 总结可以直接照这个信息结构 |
| 15 | `PiliPlus lib/common/widgets/video_popup_menu.dart:74-95` | 「AI总结」放在长按/更多菜单里，点击后请求再弹 `Dialog` | 我们的菜单项直接弹 sheet，**建议改成先请求再弹，带 loading** |

---

## 4. 它们做了而 Traces 没做的（按价值排序）

| 优先级 | 功能 | 实现难度 | 说明 |
|---|---|---|---|
| P0 | **AI 总结** | 中 | PiliPlus 走服务端 `lib/http/video.dart:879-901`；我们没有 B 站接口，得自己接 LLM 或做本地抽取式摘要 |
| P0 | **播放器内核升级（media_kit）** | 高 | pilipala 用 `media_kit + media_kit_video`（`pubspec.yaml:88-90`），支持硬解、倍速、画中画；我们现在 `video_player`，长视频/高码率会卡 |
| P1 | **弹幕系统** | 高 | `ns_danmaku` + `protobuf` 解析（`pubspec.yaml:130-135`、`lib/models/danmaku/dm.pb.dart`）；抖音没有开放弹幕接口，价值有限 |
| P1 | **下载 / 离线缓存** | 高 | PiliPlus 有完整 `download` 模块（`lib/http/download.dart`）；我们现在只有系统下载器 |
| P1 | **手势四区 + 长按倍速 + 亮度/音量竖滑** | 中 | 见 §3 的 1/2/3 |
| P2 | **评论区完整能力**（排序、楼中楼、表情、@） | 中 | 我们只有一层评论 + 展开回复 |
| P2 | **多账号切换** | 中 | PiliPlus `Accounts` 全局单例 + 每账号独立 cookieJar（`lib/utils/accounts.dart`） |
| P3 | **主题/动态取色/外观设置** | 低 | pilipala 用 `dynamic_color`（`pubspec.yaml:38`） |
| P3 | **代理设置** | 低 | `lib/http/init.dart:192-207` 用 `findProxy` 直连 |
| P3 | **统一错误/空态组件** | 低 | 见 §3 的 8/9 |

---

## 5. 三条最有价值的发现

1. **登录不要迷信「WebView 注入」**：pilipala 和 PiliPlus 都没有注入脚本，靠的是「URL 跳变回调 + 原生 CookieManager 抓取 + PersistCookieJar 持久化」（`lib/utils/cookie.dart:8-23`、`lib/utils/login_utils.dart:24-43`）。我们已经在用 WebView 养 cookie，可以直接把「三域抓取 + ignoreExpires 持久化 + 登录前清会话」这三件事补齐。
2. **手势要用手势竞技场门控，不要靠嵌套 GestureDetector**：PiliPlus 的 `isPosAllowed`（`player_gesture_recognizer.dart:5-30`）+ 25px 边缘保护（`view.dart:1187-1198`）+ 长按 `cancel` 也复位（`view.dart:1178-1185`），正好对应我们「右边缘长按 2×、横滑切页、双击点赞」三套手势互相打断的问题。
3. **PiliPlus 的图标字体是 GPL-3.0，不能直接抄**（`LICENSE:1`）；但它的「自建 family + 码位表」做法可以照做，我们现在用 IconPark SVG 是合规且更省体积的选择，不必换。

---

## 附：本次实际读过的文件

pilipala：`pubspec.yaml`、`LICENSE`、`lib/http/login.dart`、`lib/http/constants.dart`、`lib/http/init.dart`、`lib/http/interceptor.dart`、`lib/http/api.dart`（片段）、`lib/utils/login.dart`、`lib/utils/cookie.dart`、`lib/utils/utils.dart`（片段）、`lib/utils/storage.dart`（片段）、`lib/pages/webview/controller.dart`、`lib/pages/video/detail/view.dart`（片段）、`lib/pages/video/detail/reply/controller.dart`（片段）、`lib/pages/setting/view.dart`、`lib/common/widgets/http_error.dart`、`lib/common/widgets/no_data.dart`、`lib/models/common/reply_sort_type.dart`、`lib/plugin/pl_player/view.dart`（片段）。

PiliPlus：`pubspec.yaml`、`LICENSE`、`lib/http/login.dart`、`lib/http/api.dart`（片段）、`lib/http/video.dart`（片段）、`lib/utils/login_utils.dart`、`lib/common/widgets/gesture/player_gesture_recognizer.dart`、`lib/plugin/pl_player/view/view.dart`（片段）、`lib/plugin/pl_player/controller.dart`（片段）、`lib/utils/storage_pref.dart`（片段）、`lib/common/widgets/custom_icon.dart`、`lib/common/widgets/video_popup_menu.dart`（片段）、`lib/pages/video/ai_conclusion/view.dart`（片段）。
