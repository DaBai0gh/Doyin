import 'dart:async';

import 'package:flutter/material.dart';

/// 跑马灯文字：只在文字超出宽度时滚动（抖音音乐条的效果）
class MarqueeText extends StatefulWidget {
  const MarqueeText({super.key, required this.text, this.style, this.gap = 48});

  final String text;
  final TextStyle? style;
  final double gap;

  @override
  State<MarqueeText> createState() => _MarqueeTextState();
}

class _MarqueeTextState extends State<MarqueeText> {
  final ScrollController _controller = ScrollController();
  Timer? _timer;
  bool _overflow = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  @override
  void didUpdateWidget(covariant MarqueeText old) {
    super.didUpdateWidget(old);
    if (old.text != widget.text) {
      _timer?.cancel();
      _controller.jumpTo(0);
      WidgetsBinding.instance.addPostFrameCallback((_) => _start());
    }
  }

  void _start() {
    if (!mounted || !_controller.hasClients) return;
    final max = _controller.position.maxScrollExtent;
    _overflow = max > 0;
    if (!_overflow) {
      setState(() {});
      return;
    }
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(milliseconds: 40), (t) {
      if (!_controller.hasClients) return;
      final next = _controller.offset + 0.8;
      if (next >= max) {
        _controller.jumpTo(0);
      } else {
        _controller.jumpTo(next);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        controller: _controller,
        physics: const NeverScrollableScrollPhysics(),
        child: Row(
          children: [
            Text(widget.text, style: widget.style, maxLines: 1),
            if (_overflow) SizedBox(width: widget.gap),
            if (_overflow) Text(widget.text, style: widget.style, maxLines: 1),
          ],
        ),
      ),
    );
  }
}
