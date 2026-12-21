import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'ui.dart';

/// Свайп вниз закрывает плеер. Точки разлетаются от диска и гаснут по мере смахивания.
class SwipeDownDismiss extends StatefulWidget {
  final Widget child;
  const SwipeDownDismiss({super.key, required this.child});
  @override
  State<SwipeDownDismiss> createState() => _SwipeDownDismissState();
}

class _SwipeDownDismissState extends State<SwipeDownDismiss> with SingleTickerProviderStateMixin {
  static const _limit = 220.0;
  late final AnimationController spring = AnimationController(vsync: this, duration: const Duration(milliseconds: 420));
  Animation<double>? back;
  double drag = 0;
  bool closing = false;

  @override
  void initState() {
    super.initState();
    spring.addListener(() {
      if (back != null && !closing) setState(() => drag = back!.value);
    });
  }

  @override
  void dispose() {
    spring.dispose();
    super.dispose();
  }

  void _update(DragUpdateDetails d) {
    if (closing) return;
    spring.stop();
    setState(() => drag = math.max(0, drag + d.delta.dy));
  }

  void _end(DragEndDetails d) {
    if (closing) return;
    final fast = (d.primaryVelocity ?? 0) > 900;
    if (drag > _limit || fast) {
      closing = true;
      HapticFeedback.lightImpact();
      Navigator.of(context).maybePop();
      return;
    }
    back = Tween(begin: drag, end: 0.0).animate(CurvedAnimation(parent: spring, curve: Curves.easeOutBack));
    spring.forward(from: 0);
  }

  @override
  Widget build(BuildContext c) {
    final p = (drag / _limit).clamp(0.0, 1.0);
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onVerticalDragUpdate: _update,
      onVerticalDragEnd: _end,
      child: Stack(children: [
        Transform.translate(
          offset: Offset(0, drag * .35),
          child: Transform.scale(
            scale: 1 - p * .06,
            child: Opacity(opacity: 1 - p * .7, child: widget.child),
          ),
        ),
        if (p > 0)
          Positioned.fill(
            child: IgnorePointer(child: CustomPaint(painter: _Scatter(p, c.np))),
          ),
      ]),
    );
  }
}

class _Scatter extends CustomPainter {
  final double p;
  final NP np;
  _Scatter(this.p, this.np);
  @override
  void paint(Canvas cv, Size s) {
    const gap = 16.0;
    final paint = Paint()..color = np.fg.withOpacity((1 - p) * .85);
    final cx = s.width / 2, cy = s.height * .4;
    for (double y = gap / 2; y < s.height; y += gap) {
      for (double x = gap / 2; x < s.width; x += gap) {
        final dx = x - cx, dy = y - cy, d = math.sqrt(dx * dx + dy * dy) + 1;
        final push = p * p * 240 / (1 + d / 80);
        final ox = x + dx / d * push, oy = y + dy / d * push;
        final r = .9 + p * 1.6 * math.exp(-d / 260);
        cv.drawCircle(Offset(ox, oy), r, paint);
      }
    }
  }

  @override
  bool shouldRepaint(_Scatter o) => true;
}
