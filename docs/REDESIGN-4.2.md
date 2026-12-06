# Traces 4.2 改版验收

## 已实现

- 视频使用 `SizedBox.expand + ClipRect + FittedBox(BoxFit.cover)`：保持原比例铺满，横屏素材同样覆盖屏幕，多余部分裁切，不拉伸。
- 分享：系统文字分享（用户在系统面板选择应用）、复制作品链接、系统下载任务、打开抖音原作品。下载仅提示加入队列，最终成功/失败以 Android 下载通知为准。
- 长按：画面中部打开作品/播放菜单；右侧边缘临时 2×，结束或取消恢复。菜单可选择 0.5× / 1× / 1.5× / 2×、静音、分享、本次隐藏、打开原作品举报。不把本地隐藏说成远端推荐策略已修改。
- 原声：解析接口真实 `music.id/title/author/play_url`，可试听/暂停/拖动；缺少独立音轨时明确试听当前作品声音。无虚构同款作品列表。
- 搜索/主页详情播放页复用同一套分享、原声、长按流程，修复点赞/收藏返回对象覆盖播放 URL 的问题。
- 底栏改用 [David1024Smith/liquid_glass_widgets](https://github.com/David1024Smith/liquid_glass_widgets)（MIT）的 `LiquidGlass` + `LiquidRoundedSuperellipse`：shader 折射、色散、果冻指示器。选中背景与所在 tab 格子等宽等高，边缘对齐，不再缩进或拉伸。删除自研实现（`lib/widgets/liquid_glass.dart`）。
- 上一版的自研做法（已弃用，仅存档说明）曾这样做：
  - 折射层：`BackdropFilter` 先模糊再把背景**提饱和 1.55**（玻璃会把下面的颜色看得更浓），边缘再用 `ShaderMask` 叠一层 σ=34 的强模糊，做出边沿被「弯」的透镜感。
  - 镜面层：顶部弧形高光 + 长按拖动时**跟着手指走的镜面光斑** + 1px 上亮下暗的玻璃棱边。
  - 流变层：选中面是「液滴」，移动时横向拉长 16%、纵向压扁 6%，静止后回弹（`Curves.easeOutBack`）。
  - 一次扫光替代常驻循环动画，避免持续模糊重绘耗电。
  - 降低动画/高对比度时退回不透明实色，符合 HIG 的替代要求。
- 四个文字 tab + 独立发布按钮，长按滑选松手提交、取消复位。
- 实测玻璃确实透背景：同一张截图里，栏内像素 `(86,79,69)` 与紧邻栏外的 `(37,31,25)` 不同源同色，说明背景真的透上来了，不是纯色块。
- 进度线与底栏共享 `NavigationMetrics`：左右 12dp、安全区自适应、44dp 手势区域、拖动时间提示、缓冲轨道及拖动圆点。
- 转场改成自己实现的横向推入 + 淡入（`_SlideFadeTransitionsBuilder`），不再依赖 `CupertinoPageTransitionsBuilder`——它在不同 Flutter 版本里归属的库不一样，3.24 在 material、3.50 只在 cupertino，写死任何一个都会在另一边报错。
- 全 App 显式图标使用离线 Lucide SVG；自动返回/关闭/抽屉按钮通过 ActionIconTheme，消息菜单显式 SVG，倍速 ChoiceChip 去除默认字形勾选。97 个兼容别名，72 份 SVG，总计 31,518 字节。
- 朋友页明确关注流；消息页私信/互动/新关注、真实加载错误；我的页真实资料、四类作品列表、分页/失败重试、本地历史/草稿。未登录的未知账号统计显示 `—`。
- 隐藏 WebView 保留，切走 tab 的 TickerMode 禁用播放；后台/模态/拖动结束恢复播放都有守卫。

## Apple 参考与取舍

本项目是 Android Flutter 应用，采用 Apple 的布局、层级、触控、玻璃层原则；玻璃由 Flutter 近似实现，不声称使用 Apple 系统 Liquid Glass。

- [Tab bars › Best practices](https://developer.apple.com/design/human-interface-guidelines/tab-bars)："Use a tab bar to support navigation, not to provide actions." 发布按钮与四个导航 tab 分离。
- [Materials › Liquid Glass](https://developer.apple.com/design/human-interface-guidelines/materials)：玻璃只用于浮动功能层，内容列表不堆叠玻璃卡。官方 regular/clear 取舍以可读性为先，此版用较暗 regular 近似。
- apple-design 已安装的 `accessibility.md › Mobility`：推荐 44×44 控件；`layout.md › Visual hierarchy`：对齐与分组；`typography.md › Supporting Dynamic Type`：大字布局；`color.md › Liquid Glass color`：彩色视频上保持单色控件。
- 四个 tab 只保留文字是用户指定取舍，不伪称这是 Apple 原生 tab 的默认图标样式。
- 最不利条件（纯白视频）下按源码合成计算：白色文字压在玻璃面上约 **5.9:1**，高于 WCAG AA 的 4.5:1。这是颜色合成计算，不是截图目测。

## 验证层次

### 源码和资源

- native ARM Dart 分析 `lib` 与 `test`：0 error、0 warning。存在新 Flutter SDK API 弃用等 info；保留旧 Flutter 兼容代码，不把 info 说成不存在。
- `python3 tools/verify_traces_release.py`：全部图标 XML/viewBox、资源映射、名称、隐藏 WebView、进度基线检查通过。
- `git diff --check` 通过。

### Flutter 运行测试

已在匹配 Flutter engine 的 ARM `flutter_tester` 上实际运行，不只是静态分析。测试及截图的最终数量/结果以同目录交付报告为准。

### Android 待验收

- 本轮尚未生成或安装 Android APK：宿主最初无 Java/Android SDK，原 Flutter 包中的测试运行器是 x86_64。已建立隔离 ARM Flutter 测试工具链，但它不是 Android APK 构建链。
- 系统分享目标、系统下载最终结果、抖音真实网络和音乐 CDN、安装后的桌面图标，仍需要 Android APK 真机验收。
- 已更新 CI：分析 + widget 测试后构建 arm64 release；没有提交或推送本轮改动，因此 GitHub 上旧源码的构建结果不是本轮新版。

## 构建

在具备 Java 17、Android SDK 和兼容 Flutter 的机器上：

```sh
flutter pub get
flutter analyze --no-fatal-infos
flutter test
flutter build apk --release --target-platform android-arm64 \
  --obfuscate --split-debug-info=build/symbols
```

源码交付不包含本机 `.dart_tool`、环境密钥、Git 配置、已有 APK 或构建缓存。不要把旧 4.1 APK 当作本轮 4.2。
