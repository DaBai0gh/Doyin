import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// 抖音原版底栏：只有文字，中间一个方形描边的加号按钮。
///
/// 布局：首页 | 朋友 | [＋] | 消息 | 我，五等分，贴底满宽，背景纯黑不透明。
/// 加号是**空心方形**：白色 1.6px 描边的圆角方框，里面一个白色细加号，不填充。
class TracesNavBar extends StatelessWidget {
  const TracesNavBar({
    super.key,
    required this.index,
    required this.unread,
    required this.onTap,
  });

  /// 0 首页 / 1 朋友 / 3 消息 / 4 我；2 是中间的发布
  final int index;
  final int unread;
  final ValueChanged<int> onTap;

  static const _tabs = <(int, String)>[
    (0, '首页'),
    (1, '朋友'),
    (3, '消息'),
    (4, '我'),
  ];

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewPaddingOf(context).bottom;
    return ColoredBox(
      color: const Color(0xFF000000),
      child: SafeArea(
        top: false,
        minimum: EdgeInsets.only(bottom: bottom > 0 ? 0 : 6),
        child: SizedBox(
          height: 54,
          child: Row(
            children: [
              _tab(context, _tabs[0]),
              _tab(context, _tabs[1]),
              _publish(context),
              _tab(context, _tabs[2]),
              _tab(context, _tabs[3]),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tab(BuildContext context, (int, String) item) {
    final (slot, label) = item;
    final selected = index == slot;
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        child: InkResponse(
          onTap: () {
            HapticFeedback.selectionClick();
            onTap(slot);
          },
          radius: 40,
          containedInkWell: false,
          highlightColor: Colors.transparent,
          splashColor: Colors.transparent,
          child: SizedBox(
            height: 54,
            child: Stack(
              children: [
                Center(
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: selected ? 16 : 15,
                      height: 1.2,
                      color: selected
                          ? Colors.white
                          : Colors.white.withOpacity(.62),
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      letterSpacing: .2,
                    ),
                  ),
                ),
                if (slot == 3 && unread > 0)
                  Positioned(
                    top: 10,
                    left: 0,
                    right: 0,
                    child: Center(
                      child: Transform.translate(
                        offset: const Offset(24, 0),
                        child: Semantics(
                          container: true,
                          label: '$unread 条未读消息',
                          child: Container(
                            width: 7,
                            height: 7,
                            decoration: const BoxDecoration(
                              color: Color(0xFFFE2C55),
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _publish(BuildContext context) {
    return Expanded(
      child: Semantics(
        button: true,
        label: '发布作品',
        child: InkResponse(
          onTap: () {
            HapticFeedback.mediumImpact();
            onTap(2);
          },
          radius: 40,
          containedInkWell: false,
          highlightColor: Colors.transparent,
          splashColor: Colors.transparent,
          child: SizedBox(
            height: 54,
            child: Center(
              child: _HollowPlus(),
            ),
          ),
        ),
      ),
    );
  }
}

/// 空心方形 + 细加号：方框白色描边，内部不填充。
class _HollowPlus extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 30,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: Colors.white, width: 1.6),
      ),
      child: Center(
        child: SizedBox(
          width: 16,
          height: 16,
          child: CustomPaint(painter: _PlusPainter()),
        ),
      ),
    );
  }
}

class _PlusPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    final cx = size.width / 2;
    final cy = size.height / 2;
    canvas.drawLine(Offset(cx, 0), Offset(cx, size.height), paint);
    canvas.drawLine(Offset(0, cy), Offset(size.width, cy), paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
