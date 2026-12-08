import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

/// Wraps any widget and plays a left-right shake + medium haptic when
/// [errorText] transitions from null to non-null.
///
/// Drop it around any dropdown or custom field that cannot carry its own
/// animation controller (e.g. [DropdownMenu]).
class ShakeWidget extends StatefulWidget {
  final Widget child;
  final String? errorText;
  final int shakeTrigger;

  const ShakeWidget({
    super.key,
    required this.child,
    this.errorText,
    this.shakeTrigger = 0,
  });

  @override
  State<ShakeWidget> createState() => _ShakeWidgetState();
}

class _ShakeWidgetState extends State<ShakeWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 480),
    );
    _animation = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0.0, end: -8.0), weight: 1),
      TweenSequenceItem(tween: Tween(begin: -8.0, end: 8.0), weight: 2),
      TweenSequenceItem(tween: Tween(begin: 8.0, end: -6.0), weight: 2),
      TweenSequenceItem(tween: Tween(begin: -6.0, end: 6.0), weight: 2),
      TweenSequenceItem(tween: Tween(begin: 6.0, end: -4.0), weight: 2),
      TweenSequenceItem(tween: Tween(begin: -4.0, end: 4.0), weight: 2),
      TweenSequenceItem(tween: Tween(begin: 4.0, end: 0.0), weight: 1),
    ]).animate(_controller);
  }

  @override
  void didUpdateWidget(ShakeWidget old) {
    super.didUpdateWidget(old);
    final errorAppeared = old.errorText == null && widget.errorText != null;
    final validationRequested =
        old.shakeTrigger != widget.shakeTrigger && widget.errorText != null;
    if (errorAppeared || validationRequested) {
      HapticFeedback.mediumImpact();
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) => Transform.translate(
        offset: Offset(_animation.value, 0),
        child: child,
      ),
      child: widget.child,
    );
  }
}
