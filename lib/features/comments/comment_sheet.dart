import '../../widgets/app_icon.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../data/api/douyin_api.dart';
import '../../data/models/comment.dart';
import '../../data/models/video.dart';
import '../../state/comment_controller.dart';
import '../../widgets/avatar.dart';
import '../../widgets/peek_preview.dart';
import '../feed/ai_summary_sheet.dart';
import '../profile/user_profile_page.dart';
import '../../data/models/user.dart';
import 'package:flutter/services.dart';
import '../../widgets/empty_state.dart';

/// 弹出评论区（抖音式半屏抽屉）
Future<void> showCommentSheet(
  BuildContext context, {
  required VideoItem video,
  VoidCallback? onSent,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => CommentSheet(video: video, onSent: onSent),
  );
}

class CommentSheet extends StatelessWidget {
  const CommentSheet({super.key, required this.video, this.onSent});

  final VideoItem video;
  final VoidCallback? onSent;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (ctx) =>
          CommentController(api: ctx.read<DouyinApi>(), awemeId: video.id)
            ..load(),
      child: _CommentSheetBody(video: video, onSent: onSent),
    );
  }
}

class _CommentSheetBody extends StatefulWidget {
  const _CommentSheetBody({required this.video, this.onSent});

  final VideoItem video;
  final VoidCallback? onSent;

  @override
  State<_CommentSheetBody> createState() => _CommentSheetBodyState();
}

class _CommentSheetBodyState extends State<_CommentSheetBody> {
  final TextEditingController _input = TextEditingController();
  final FocusNode _focus = FocusNode();
  final ScrollController _scroll = ScrollController();

  @override
  void dispose() {
    _input.dispose();
    _focus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _input.text;
    if (text.trim().isEmpty) return;
    final c = context.read<CommentController>();
    _input.clear();
    await c.send(text);
    widget.onSent?.call();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<CommentController>();
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: DraggableScrollableSheet(
        initialChildSize: 0.72,
        minChildSize: 0.4,
        maxChildSize: 0.95,
        expand: false,
        builder: (context, sheetController) {
          return Container(
            decoration: const BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
            ),
            child: Column(
              children: [
                SizedBox(
                  height: 34,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Text(
                        '${Fmt.count(widget.video.commentCount)} 条评论',
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Padding(
                          padding: const EdgeInsets.only(left: 12),
                          child: TextButton(
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 4),
                              minimumSize: const Size(0, 30),
                              foregroundColor: AppColors.textPrimary,
                            ),
                            onPressed: () => showAiSummary(
                              context,
                              widget.video,
                              sourceLabel: widget.video.isImagePost
                                  ? '依据图文文案与这 ${widget.video.commentCount} 条评论提炼'
                                  : '依据文案与评论区提炼',
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                AppIcon(AppIcons.info_outline, size: 14),
                                SizedBox(width: 4),
                                Text(
                                  '总结评论',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      Align(
                        alignment: Alignment.centerRight,
                        child: IconButton(
                          icon: const AppIcon(AppIcons.close, size: 20),
                          color: AppColors.textSecondary,
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: c.loading && c.comments.isEmpty
                      ? const Center(
                          child: SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white38,
                            ),
                          ),
                        )
                      : c.comments.isEmpty
                          ? const EmptyState(
                              icon: AppIcons.mode_comment_outlined,
                              text: '还没有评论，来抢首评',
                            )
                          : ListView.builder(
                              controller: sheetController,
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              itemCount: c.comments.length,
                              itemBuilder: (context, i) {
                                final comment = c.comments[i];
                                return _CommentTile(
                                  comment: comment,
                                  onLike: () => c.toggleLike(comment),
                                  onReply: () {
                                    c.setReplyTarget(comment);
                                    _focus.requestFocus();
                                  },
                                  onToggleReplies: () =>
                                      c.toggleReplies(comment),
                                );
                              },
                            ),
                ),
                _InputBar(
                  controller: _input,
                  focusNode: _focus,
                  hint: c.replyTarget == null
                      ? '说点什么...'
                      : '回复 @${c.replyTarget!.user.nickname}',
                  sending: c.sending,
                  onClearReply: () => c.setReplyTarget(null),
                  onSend: _send,
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _CommentTile extends StatelessWidget {
  const _CommentTile({
    required this.comment,
    required this.onLike,
    required this.onReply,
    required this.onToggleReplies,
  });

  final Comment comment;
  final VoidCallback onLike;
  final VoidCallback onReply;
  final VoidCallback onToggleReplies;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PeekPreview(
            longPressDelay: const Duration(milliseconds: 260),
            preview: (_) => _UserPeek(user: comment.user),
            actions: [
              PeekAction(
                icon: AppIcons.person,
                label: '查看主页',
                onSelected: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => UserProfilePage(uid: comment.user.uid),
                  ),
                ),
              ),
            ],
            child: Avatar(url: comment.user.avatar, size: 34),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  comment.user.nickname,
                  style: const TextStyle(
                    color: AppColors.textTertiary,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 2),
                PeekPreview(
                  longPressDelay: const Duration(milliseconds: 300),
                  preview: (_) => _CommentPeek(comment: comment),
                  actions: [
                    PeekAction(
                      icon: AppIcons.copy,
                      label: '复制评论',
                      onSelected: () => Clipboard.setData(
                        ClipboardData(text: comment.text),
                      ),
                    ),
                    PeekAction(
                      icon: AppIcons.chat_bubble_outline,
                      label: '回复',
                      onSelected: onReply,
                    ),
                    PeekAction(
                      icon: AppIcons.flag_outlined,
                      label: '举报这条评论',
                      destructive: true,
                      onSelected: () => context
                          .read<DouyinApi>()
                          .report(comment.id, 'comment'),
                    ),
                  ],
                  child: Text(
                    comment.text,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 14,
                      height: 1.35,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Text(
                      Fmt.timeAgo(comment.createTime),
                      style: const TextStyle(
                        color: AppColors.textTertiary,
                        fontSize: 11,
                      ),
                    ),
                    const SizedBox(width: 14),
                    GestureDetector(
                      onTap: onReply,
                      child: const Text(
                        '回复',
                        style: TextStyle(
                          color: AppColors.textTertiary,
                          fontSize: 11,
                        ),
                      ),
                    ),
                    if (comment.replyCount > 0) ...[
                      const SizedBox(width: 14),
                      GestureDetector(
                        onTap: onToggleReplies,
                        child: Text(
                          comment.replies.isEmpty
                              ? '展开 ${comment.replyCount} 条回复'
                              : '收起回复',
                          style: const TextStyle(
                            color: AppColors.douyinCyan,
                            fontSize: 11,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                if (comment.replies.isNotEmpty)
                  Container(
                    margin: const EdgeInsets.only(top: 8),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceHigh,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: comment.replies
                          .map(
                            (r) => Padding(
                              padding: const EdgeInsets.only(bottom: 6),
                              child: RichText(
                                text: TextSpan(
                                  children: [
                                    TextSpan(
                                      text: '${r.user.nickname}：',
                                      style: const TextStyle(
                                        color: AppColors.textTertiary,
                                        fontSize: 12,
                                      ),
                                    ),
                                    TextSpan(
                                      text: r.text,
                                      style: const TextStyle(
                                        color: AppColors.textPrimary,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            children: [
              GestureDetector(
                onTap: onLike,
                child: AppIcon(
                  comment.isLiked
                      ? AppIcons.favorite
                      : AppIcons.favorite_border,
                  filled: comment.isLiked,
                  size: 16,
                  color:
                      comment.isLiked ? AppColors.like : AppColors.textTertiary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                Fmt.count(comment.diggCount),
                style: const TextStyle(
                  color: AppColors.textTertiary,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _InputBar extends StatelessWidget {
  const _InputBar({
    required this.controller,
    required this.focusNode,
    required this.hint,
    required this.sending,
    required this.onSend,
    required this.onClearReply,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final String hint;
  final bool sending;
  final VoidCallback onSend;
  final VoidCallback onClearReply;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(top: BorderSide(color: AppColors.divider, width: 0.5)),
        ),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: controller,
                focusNode: focusNode,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 14,
                ),
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => onSend(),
                decoration: InputDecoration(hintText: hint),
              ),
            ),
            const SizedBox(width: 8),
            IconButton(
              onPressed: sending ? null : onSend,
              icon: sending
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white38,
                      ),
                    )
                  : const AppIcon(AppIcons.send, color: AppColors.douyinRed),
            ),
          ],
        ),
      ),
    );
  }
}

/// 评论骨架：比转圈更像"正在加载内容"
class _CommentSkeleton extends StatefulWidget {
  const _CommentSkeleton();

  @override
  State<_CommentSkeleton> createState() => _CommentSkeletonState();
}

class _CommentSkeletonState extends State<_CommentSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1000),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final o = 0.30 + _c.value * 0.22;
        Widget box(double w, double h, {double r = 5}) => Container(
              width: w,
              height: h,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(o * 0.35),
                borderRadius: BorderRadius.circular(r),
              ),
            );
        return ListView.builder(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          itemCount: 5,
          itemBuilder: (_, i) => Padding(
            padding: const EdgeInsets.only(bottom: 18),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withOpacity(o * 0.3),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      box(60, 10),
                      const SizedBox(height: 8),
                      box(double.infinity, 11),
                      const SizedBox(height: 6),
                      box(180, 11),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// 评论长按预览：原评论 + 作者 + 点赞数
class _CommentPeek extends StatelessWidget {
  const _CommentPeek({required this.comment});
  final Comment comment;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: const Color(0xFF17171A),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Avatar(url: comment.user.avatar, size: 28),
              const SizedBox(width: 8),
              Expanded(
                child: Text(comment.user.nickname,
                    style: const TextStyle(fontSize: 13)),
              ),
            ]),
            const SizedBox(height: 12),
            Text(comment.text,
                style: const TextStyle(fontSize: 15, height: 1.4)),
            const Spacer(),
            Text(
                '${Fmt.count(comment.diggCount)} 赞 · ${Fmt.timeAgo(comment.createTime)}',
                style: const TextStyle(
                    fontSize: 12, color: AppColors.textTertiary)),
          ],
        ),
      ),
    );
  }
}

/// 用户长按预览
class _UserPeek extends StatelessWidget {
  const _UserPeek({required this.user});
  final User user;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: const Color(0xFF17171A),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Avatar(url: user.avatar, size: 96),
            const SizedBox(height: 14),
            Text(user.nickname,
                style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text(
              '${Fmt.count(user.followerCount)} 粉丝 · ${Fmt.count(user.awemeCount)} 作品',
              style:
                  const TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}
