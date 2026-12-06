# Traces 图标来源与使用

## 来源

Traces 的显式界面图标统一采用字节跳动开源的 [IconPark](https://github.com/bytedance/iconpark) 官方 SVG，不再混用 Material 字形，也没有手绘路径。

- 上游仓库：[bytedance/iconpark](https://github.com/bytedance/iconpark)。
- 下载路径：`https://raw.githubusercontent.com/bytedance/iconpark/master/source/<分类>/<name>.svg`。
- 资源随安装包打包，显示图标不依赖联网。
- 许可为 **Apache License 2.0**，原文见 [LICENSE.txt](../assets/icons/LICENSE.txt)。
- [sources.json](../assets/icons/sources.json) 保存每个原始 SVG 的 URL、字节数和 SHA-256，用于复核版本及来源。

## 视觉语言

IconPark 原图是 48 × 48、4px 描边；本地统一缩到 24 × 24、2px 描边，并按缩放后的边界做 1 单位留白。这样在 34px 显示时描边约 2.8px，和之前 Lucide 的视觉重量一致，不会出现「同一个界面里图标忽大忽小」。点赞、评论、收藏、分享分别使用 `heart`、`message-circle`、`star`、`forward`。选中点赞/收藏沿用同一个上游几何，只把填充打开；`*-filled.svg` 变体没有改动任何路径。

图标仅负责表达图形。触控区域由外层控件提供，图标显示尺寸不等于触控尺寸。纯图标按钮通过外层 `tooltip`/`Semantics` 或 `AppIcon.semanticLabel` 添加朗读标签；装饰性图标默认不进入朗读树。

依据 apple-design 已读取的 `accessibility.md › Mobility`：默认控制区域 44 × 44 pt；`layout.md › Visual hierarchy`：同组元素统一轴线；`typography.md › Conveying hierarchy`：同类界面符号保持一致的视觉层级。Android/Flutter 采用这些基础原则，而不是声称 Lucide 是 Apple 的 SF Symbols。

## 接口

```dart
const AppIcon(
  AppIcons.share,
  size: 28,
  color: Colors.white,
  semanticLabel: '分享',
);

const AppIcon(
  AppIcons.favorite,
  filled: true,
  color: Colors.red,
);
```

- `AppIcons.<旧名称>` 是 `String` 常量，菜单模型中的 `IconData` 改为 `String`。
- `AppIcon` 继承 `IconTheme` 默认颜色/尺寸，并保留颜色原有透明度。
- `filled` 对 `heart`、`star`、`play`、`circle` 生效。
- `shadows` 使用同一个上游 SVG 的模糊副本绘制阴影，仍没有自绘图标路径。
- `DyIconType`/`DouyinIcon` 接口保留，内部全部使用 Lucide。

## 验证

本轮已通过 XML 解析逐个校验 73 份 SVG 的格式、24 × 24 viewBox 和资源存在性；95 个初始兼容名称覆盖旧引用，新增页面名称通过别名补齐。定向 Dart 分析未发现类型错误或警告。实际设备上的渲染与触控仍需随父任务 APK 做截图验收。
