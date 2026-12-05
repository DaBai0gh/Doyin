# 设计评审（按 apple-design skill 流程）

关键词：平台 = Android/Flutter；类别 = 短视频；产物 = 源码。

## 已修（有数字）

| 发现 | 依据 | 修改 |
|---|---|---|
| 辅助文字对比度 5.3:1，压不住视频背景 | `accessibility.md`：≤17pt 需 4.5:1 | `textTertiary` 从 `#80FFFFFF` → `#99FFFFFF`，对纯黑 7.4:1 |
| 右侧互动按钮宽 34，低于触控下限 | `accessibility.md`：控件默认 44×44 | 每个按钮包 `SizedBox(width: 48)`，实际 48×56 |
| 动效时长散落（110/180/220/380/650ms） | `motion.md`：短、可预期 | 收进 `tokens.dart` 的 `motionFast=180ms` / `motionBase=240ms` / `easeOutCubic` |
| 错误文案是 Dio 原始英文 | `writing.md`：说清问题和怎么修 | 翻译成「接口不存在 / 被抖音拒绝 / 请求太频繁 / 网络连接失败」 |
| 空态只报错不给下一步 | `feedback.md` | 空态一律带「重新加载」或「去登录」 |

## 保留（不改）

- **液态玻璃只用在悬浮底栏**，内容区仍是实色 `#161823`。`liquid-glass.md` 要求玻璃只作用于浮动功能层，不能铺进内容。
- **类型阶 17/15/13/11**，符合 iOS 默认 17pt / 最小 11pt。
- **图标用 Material Rounded 一套**：同语言、同粗细，比自绘 SVG 稳定（自绘那版在真机上心形/评论渲染不出来）。

## 待办

- 各页 8pt 网格复查（当前是 4 的倍数）
- 大字号（系统最大字体）适配检查
- 减少动态效果（reduced motion）分支
