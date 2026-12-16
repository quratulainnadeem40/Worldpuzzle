import 'dart:async';

import 'package:flutter/material.dart';
import 'package:world_puzzle/service/feedback_service.dart';

class ArcadeButton extends StatefulWidget {
  final Widget child;
  final VoidCallback onTap;
  final List<Color> gradient;
  final Color shadowColor;
  final Color borderColor;
  final double borderRadius;
  final EdgeInsetsGeometry padding;
  final double depth;
  final Future<void> Function()? onFeedback;

  const ArcadeButton({
    super.key,
    required this.child,
    required this.onTap,
    this.gradient = const [Color(0xFF2B6CB0), Color(0xFF132D63)],
    this.shadowColor = const Color(0xFF091636),
    this.borderColor = const Color(0xFF63B3ED),
    this.borderRadius = 24,
    this.padding = const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
    this.depth = 4,
    this.onFeedback,
  });

  @override
  State<ArcadeButton> createState() => _ArcadeButtonState();
}

class _ArcadeButtonState extends State<ArcadeButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        final playFeedback = widget.onFeedback;
        if (playFeedback == null) {
          unawaited(FeedbackService.tap());
        } else {
          unawaited(playFeedback());
        }
        widget.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 90),
        transform: Matrix4.translationValues(0, _pressed ? widget.depth : 0, 0),
        padding: widget.padding,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: widget.gradient,
          ),
          borderRadius: BorderRadius.circular(widget.borderRadius),
          border: Border.all(color: widget.borderColor, width: 2),
          boxShadow: _pressed
              ? []
              : [
                  BoxShadow(
                    color: widget.shadowColor,
                    offset: Offset(0, widget.depth),
                    blurRadius: 0,
                  ),
                  BoxShadow(
                    color: widget.borderColor.withValues(alpha: 0.35),
                    blurRadius: 10,
                    spreadRadius: 1,
                  ),
                ],
        ),
        child: widget.child,
      ),
    );
  }
}
