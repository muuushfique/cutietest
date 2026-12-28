import 'dart:math';

import 'package:material_ui/material_ui.dart';

class PlayingBars extends StatefulWidget {
  const PlayingBars({
    super.key,
    required this.color,
    this.isPlaying = true,
    this.size = 16,
  });

  final Color color;
  final bool isPlaying;
  final double size;

  @override
  State<PlayingBars> createState() => _PlayingBarsState();
}

class _PlayingBarsState extends State<PlayingBars>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    if (widget.isPlaying) _controller.repeat();
  }

  @override
  void didUpdateWidget(covariant PlayingBars oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isPlaying && !_controller.isAnimating) {
      _controller.repeat();
    } else if (!widget.isPlaying && _controller.isAnimating) {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final t = _controller.value * 2 * pi;
          final h1 = widget.isPlaying ? 0.35 + 0.65 * ((sin(t) + 1) / 2) : 0.3;
          final h2 = widget.isPlaying
              ? 0.35 + 0.65 * ((sin(t + 1.8) + 1) / 2)
              : 0.55;
          final h3 = widget.isPlaying
              ? 0.35 + 0.65 * ((sin(t + 3.4) + 1) / 2)
              : 0.25;
          return Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              _bar(h1),
              _bar(h2),
              _bar(h3),
            ],
          );
        },
      ),
    );
  }

  Widget _bar(double factor) {
    return Container(
      width: widget.size * 0.23,
      height: widget.size * factor,
      decoration: BoxDecoration(
        color: widget.color,
        borderRadius: BorderRadius.circular(2),
      ),
    );
  }
}
