# 抖音能力 → 本客户端实现对照

「抖音里能干的，这个也能干」的落地清单。✅ 已实现（含离线数据）／🟡 占位可接／⬜ 未做。

| 抖音功能 | 状态 | 实现位置 |
|---|---|---|
| 推荐流上下滑 | ✅ | `features/feed/feed_page.dart` + `video_card.dart` |
| 关注流 | ✅ | `FeedPage(initialTab: 0)` |
| 朋友/熟人页 | 🟡 | `main_shell.dart` 第二 Tab 复用关注流 |
| 同城 | 🟡 | 接口已留（feed 加 city 参数即可） |
| 单击暂停 / 双击点赞 / 长按倍速 | ✅ | `video_card.dart` |
| 右滑进主页 | ✅ | `video_card.dart` `onHorizontalDragEnd` |
| 进度条拖拽 | ✅ | `feed/widgets/play_progress.dart` |
| 点赞 | ✅ | `FeedController.toggleLike` |
| 收藏 | ✅ | `FeedController.toggleCollect` |
| 评论列表 / 二级评论 / 发评论 / 评论点赞 | ✅ | `features/comments/comment_sheet.dart` |
| 回复某人评论 | ✅ | 输入框 replyTarget |
| 分享面板 | 🟡 | 复制链接已通（Clipboard），渠道分享待接 `share_plus` |
| 不感兴趣 | ✅ | `FeedController.notInterested` |
| 举报 | 🟡 | 接口 `report` 已留，UI 入口在「更多」 |
| 关注 / 取关 | ✅ | `toggleFollow` |
| 搜索（关键词） | ✅ | `features/search/search_page.dart` |
| 搜索联想 | ✅ | `SearchController.onInput` |
| 抖音热榜 | ✅ | `SearchController.loadHot` |
| 搜索结果分 Tab（视频/用户） | ✅ | `_Results` |
| 搜索历史 | ✅ | `SearchController.history`（内存，可接 SharedPreferences） |
| 个人主页四 Tab | ✅ | `user_profile_page.dart` |
| 编辑资料 | ✅ | `features/profile/edit_profile_page.dart`（本地覆盖 + `/user/update/`） |
| 粉丝/关注列表页 | ✅ | `features/profile/user_list_page.dart` |
| 私信列表 / 会话 / 发消息 | ✅ | `features/messages/*` |
| 通知（赞、评论、@、关注） | ✅ | `MessageController.notices` |
| 消息未读角标 | ✅ | `main_shell.dart` |
| 发布作品 | ✅ | 相册/拍摄选素材 → `BridgeDouyinApi.publish` → 开放平台真上传发布 |
| 拍摄 / 相册 | ✅ | `image_picker`：相册选视频 / 直接拍摄 + 本地预览 |
| 选音乐 / 加位置 / 可见范围 | 🟡 | 发布页有入口，弹层待做 |
| 草稿箱 | ✅ | `data/local/local_store.dart` + `local_list_page.dart` |
| 观看历史 | ✅ | 滑到就记，本地 200 条，可清空 |
| 直播 | 🟡 | 占位页 + 接入说明（需 flv 内核 + /webcast/feed） |
| 商城 / 团购 | 🟡 | 占位页 + 说明（抖店开放平台，需资质） |
| 扫一扫 | 🟡 | 占位页 + `mobile_scanner` 接入说明 |

## 接口映射（live 模式）

| 行为 | 路径 |
|---|---|
| 推荐流 | `/aweme/v1/web/tab/feed/` |
| 关注流 | `/aweme/v1/web/feed/follow/` |
| 视频详情 | `/aweme/v1/web/aweme/detail/` |
| 点赞 | `/aweme/v1/web/commit/item/digg/` |
| 收藏 | `/aweme/v1/web/aweme/collect/` |
| 评论列表 | `/aweme/v1/web/comment/list/` |
| 评论回复列表 | `/aweme/v1/web/comment/list/reply/` |
| 发评论 | `/aweme/v1/web/comment/publish/` |
| 关注用户 | `/aweme/v1/web/commit/follow/user/` |
| 搜索视频 | `/aweme/v1/web/search/item/` |
| 搜索用户 | `/aweme/v1/web/discover/search/` |
| 热搜 | `/aweme/v1/web/hot/search/list/` |
| 用户主页 | `/aweme/v1/web/user/profile/other/` |
| 用户作品 | `/aweme/v1/web/aweme/post/` |
| 会话列表 | `/aweme/v1/web/im/conversation/list/` |
| 发消息 | `/aweme/v1/web/im/message/send/` |

这些路径可能随版本变化——全部集中在 `lib/data/api/http_douyin_api.dart`，改一处即可。
