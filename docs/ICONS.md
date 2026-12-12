# 图标来源、映射与验证

## 来源与许可

本项目使用 [Lucide](https://github.com/lucide-icons/lucide) 的 `lucide-static` **0.468.0** 矢量图标，随应用离线打包。可直接取得的示例：[heart.svg](https://cdn.jsdelivr.net/npm/lucide-static@0.468.0/icons/heart.svg)、[house.svg](https://cdn.jsdelivr.net/npm/lucide-static@0.468.0/icons/house.svg)；发布包的 [LICENSE](https://cdn.jsdelivr.net/npm/lucide-static@0.468.0/LICENSE) 为 ISC，并列明 Feather 相关版权。本地保留许可原文：[LICENSE.txt](../assets/icons/LICENSE.txt)。原图清单、来源 URL 和校验值见 [sources.json](../assets/icons/sources.json)；`aliases` 中记录兼容名称对应的上游文件及本地哈希。`*-filled.svg` 在原图基础上将根节点 `fill` 从 `none` 改成 `currentColor`，保留原路径。

[iconfont 抖音搜索](https://www.iconfont.cn/search/index?searchType=icon&q=%E6%8A%96%E9%9F%B3)的可取得页面仅返回站点标题，未取得可核验的具体图标及其许可，故采用上述开源替代。Lucide 是视觉近似的通用图标，并非抖音官方或抖音同源素材，也不是 SF Symbols。

## 互动按钮

| 按钮 | 资源路径 | 形状 / 选中态 |
| --- | --- | --- |
| 点赞 | `assets/icons/heart.svg`；选中 `heart-filled.svg` | 圆润心形轮廓；选中实心心形 |
| 评论 | `assets/icons/message-circle.svg` | 圆形对话气泡带尾巴 |
| 收藏 | `assets/icons/star.svg`；选中 `star-filled.svg` | 五角星轮廓；选中实心星形 |
| 分享 | `assets/icons/forward.svg` | 向右弯的转发箭头 |
| 播放 | `assets/icons/play.svg`；`filled: true` 使用 `play-filled.svg` | 向右三角形，支持实心 |

`DouyinIcon` 将这五种语义映射到 `AppIcon`；`filled` 对 `heart`、`star`、`play`、`circle` 选择各自实心文件，其他名称保持原图。SVG 用 `currentColor` 和 Flutter `ColorFilter` 着色。选中态同时改变轮廓/实心和颜色，避免仅依赖颜色区分。旧 `dy_*` 资源及常量保留作为 Lucide 兼容别名；精确对应关系见 `sources.json` 的 `aliases`。

`AppIcon` 接收尺寸、颜色、`semanticLabel` 和阴影；无标签图标默认从语义树排除，交互按钮应由外层提供语义标签。图标尺寸不等于点击区域：Apple HIG [Accessibility › Mobility](https://developer.apple.com/design/human-interface-guidelines/accessibility) 给出 iOS 默认 44 × 44 pt 控件尺寸，可供 Flutter 移动端设计参考。

## 验证记录

- 本轮 Python XML 解析通过全部 85 个 SVG；核对 `heart`、`star` 的普通/选中路径一致，填充分别为 `none`/`currentColor`。
- 项目 `pubspec.yaml` 声明打包 `assets/icons/`，互动组件引用的四个普通资源与选中资源存在。
- 当前运行环境 PATH 未找到 Flutter/Dart，尚未运行 Flutter widget 测试或设备截图；XML 与路径检查不等同于真实像素渲染验证。建议在 Flutter 环境运行 `flutter test test/app_icon_test.dart`，并在浅色、深色视频帧上查看点赞/收藏切换的轮廓与实心。
