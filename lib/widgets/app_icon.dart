// ignore_for_file: constant_identifier_names

import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Lucide SVG assets, bundled locally so controls work without a connection.
class AppIcon extends StatelessWidget {
  const AppIcon(
    this.icon, {
    super.key,
    this.size,
    this.color,
    this.semanticLabel,
    this.filled = false,
    this.shadows,
  });

  final String icon;
  final double? size;
  final Color? color;
  final String? semanticLabel;
  final bool filled;
  final List<Shadow>? shadows;

  @override
  Widget build(BuildContext context) {
    final theme = IconTheme.of(context);
    final dimension = size ?? theme.size ?? 24;
    final sourceColor = color ?? theme.color ?? Colors.white;
    final resolvedColor = sourceColor.withOpacity(
      sourceColor.opacity * (theme.opacity ?? 1),
    );
    final fillable = const {'heart', 'star', 'play', 'circle'}.contains(icon);
    final name = filled && fillable ? '$icon-filled' : icon;
    Widget picture(Color tint, {String? label}) => SvgPicture.asset(
          'assets/icons/$name.svg',
          width: dimension,
          height: dimension,
          fit: BoxFit.contain,
          colorFilter: ColorFilter.mode(tint, BlendMode.srcIn),
          theme: SvgTheme(currentColor: tint),
          semanticsLabel: label,
          excludeFromSemantics: label == null,
        );
    final foreground = picture(resolvedColor, label: semanticLabel);
    if (shadows == null || shadows!.isEmpty) return foreground;
    return SizedBox(
      width: dimension,
      height: dimension,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          for (final shadow in shadows!)
            IgnorePointer(
              child: Transform.translate(
                offset: shadow.offset,
                child: ImageFiltered(
                  imageFilter: ImageFilter.blur(
                    sigmaX: shadow.blurSigma,
                    sigmaY: shadow.blurSigma,
                  ),
                  child: picture(shadow.color),
                ),
              ),
            ),
          foreground,
        ],
      ),
    );
  }
}

/// Compatibility names keep action meanings stable while sharing one icon set.
abstract final class AppIcons {
  static const add = 'plus';
  static const add_rounded = 'plus';
  static const alternate_email = 'at-sign';
  static const arrow_back_ios_new = 'chevron-left';
  static const cable = 'cable';
  static const campaign_outlined = 'megaphone';
  static const campagne = 'flashlight';
  static const chat_bubble_outline = 'message-circle';
  static const chat_bubble_outline_rounded = 'message-circle';
  static const chat_bubble_rounded = 'message-circle';
  static const check = 'check';
  static const chevron_right = 'chevron-right';
  static const circle = 'circle';
  static const close = 'x';
  static const code = 'code';
  static const construction_outlined = 'construction';
  static const copy = 'copy';
  static const content_copy = 'copy';
  static const delete_outline = 'trash-2';
  static const dns_outlined = 'server';
  static const download_outlined = 'download';
  static const edit_note = 'notebook-pen';
  static const edit_outlined = 'pencil';
  static const favorite = 'heart';
  static const favorite_border = 'heart';
  static const favorite_border_rounded = 'heart';
  static const favorite_rounded = 'heart';
  static const flag_outlined = 'flag';
  static const graphic_eq = 'audio-lines';
  static const history = 'history';
  static const inbox_outlined = 'inbox';
  static const info_outline = 'info';
  static const ios_share = 'share';
  static const link = 'link';
  static const live_tv_outlined = 'tv';
  static const local_fire_department = 'flame';
  static const location_on_outlined = 'map-pin';
  static const lock_outline = 'lock';
  static const login_rounded = 'log-in';
  static const menu = 'menu';
  static const mode_comment = 'message-circle';
  static const mode_comment_outlined = 'message-circle';
  static const mode_comment_rounded = 'message-circle';
  static const monitor_heart_outlined = 'activity';
  static const more_horiz = 'ellipsis';
  static const movie_outlined = 'clapperboard';
  static const music_note = 'music-2';
  static const notifications_none = 'bell';
  static const open_in_new = 'external-link';
  static const palette_outlined = 'palette';
  static const people_outline = 'users';
  static const person = 'user-round';
  static const person_add = 'user-round-plus';
  static const person_add_alt = 'user-round-plus';
  static const person_add_alt_1_rounded = 'user-round-plus';
  static const person_off_outlined = 'user-round-x';
  static const person_outline = 'user-round';
  static const photo_library_outlined = 'images';
  static const play_arrow = 'play';
  static const play_arrow_rounded = 'play';
  static const qr_code_2 = 'qr-code';
  static const refresh = 'rotate-cw';
  static const remove_red_eye = 'eye';
  static const reply_rounded = 'forward';
  static const search = 'search';
  static const send = 'send';
  static const settings_outlined = 'settings';
  static const speed = 'gauge';
  static const star_border = 'star';
  static const star_border_rounded = 'star';
  static const star_rounded = 'star';
  static const thumb_down_alt_outlined = 'thumbs-down';
  static const videocam_off_outlined = 'video-off';
  static const videocam_outlined = 'video';
  static const wifi_off = 'wifi-off';
  static const pause = 'pause';
  static const volume_2 = 'volume-2';
  static const volume_up = 'volume-2';
  static const volume_off = 'volume-x';
  static const external_link = 'external-link';
  static const music = 'music-2';
  static const share = 'forward';
  static const settings = 'settings';
  static const notifications = 'bell';
  static const groups = 'users';
  static const person_add_alt_1 = 'user-round-plus';
  static const bookmark = 'bookmark';
  static const bookmark_border = 'bookmark';
  static const logout = 'log-out';
  static const headphones = 'headphones';
  static const check_circle_outline = 'circle-check';
  static const arrow_forward = 'arrow-right';
  static const arrow_back = 'arrow-left';
  static const mail_outline = 'mail';
  static const chat_bubble = 'message-circle';
  static const star = 'star';
  static const drafts_outlined = 'notebook-pen';
  static const person_add_outlined = 'user-round-plus';
  static const play_triangle = 'play';
  // 字节 IconPark 的抖音同源字形（点赞/评论/收藏/分享/加号/音符）
  static const dy_like = 'dy_like';
  static const dy_comment = 'dy_comment';
  static const dy_star = 'dy_star';
  static const dy_share = 'dy_share';
  static const dy_plus = 'dy_plus';
  static const dy_music = 'dy_music';
  static const dy_home = 'dy_home';
  static const dy_friends = 'dy_friends';
  static const dy_msg = 'dy_msg';
  static const dy_me = 'dy_me';
  static const dy_play = 'dy_play';
  static const dy_search = 'dy_search';
}
