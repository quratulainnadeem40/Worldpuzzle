import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/sprites.dart';
import '../../core/theme/palette.dart';
import '../../core/theme/app_text.dart';

/// Pill button with a small press-down response. [filled] is the gold call
/// to action; outlined buttons are for secondary choices.
class ShahiButton extends StatefulWidget {
  const ShahiButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.filled = true,
    this.icon,
    this.height = 60,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool filled;
  final IconData? icon;
  final double height;

  @override
  State<ShahiButton> createState() => _ShahiButtonState();
}

class _ShahiButtonState extends State<ShahiButton> {
  static const _lip = 4.0;
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    final fg = widget.filled ? Palette.maroonDeep : Palette.goldSoft;
    final textStyle =
        widget.filled ? AppText.title(widget.height > 54 ? 20 : 16, color: fg) : AppText.strong(16, color: fg);

    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.label,
      child: GestureDetector(
        onTapDown: enabled ? (_) => setState(() => _down = true) : null,
        onTapCancel: () => setState(() => _down = false),
        onTapUp: enabled
            ? (_) {
                setState(() => _down = false);
                HapticFeedback.selectionClick();
                widget.onPressed!();
              }
            : null,
        child: AnimatedOpacity(
          opacity: enabled ? 1 : 0.45,
          duration: const Duration(milliseconds: 150),
          // A chunky button with a solid lip underneath; pressing pushes the
          // face down onto the lip, like a real arcade key.
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 70),
            height: widget.height,
            margin: EdgeInsets.only(top: _down ? _lip : 0, bottom: _down ? 0 : _lip),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(widget.height * 0.32),
              boxShadow: [
                BoxShadow(
                  color: widget.filled ? const Color(0xFF8A5A14) : const Color(0x66000000),
                  offset: Offset(0, _down ? 1 : _lip),
                ),
              ],
            ),
            child: Container(
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              decoration: BoxDecoration(
                gradient: widget.filled
                    ? const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0xFFFFE08A), Palette.gold, Color(0xFFC8912E)],
                        stops: [0, 0.55, 1],
                      )
                    : null,
                color: widget.filled ? null : Palette.maroonDeep,
                borderRadius: BorderRadius.circular(widget.height * 0.32),
                border: Border.all(
                  color: widget.filled ? const Color(0xFFFFF1C4) : Palette.gold,
                  width: widget.filled ? 1.2 : 1.5,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (widget.icon != null) ...[
                    Icon(widget.icon, color: fg, size: 22),
                    const SizedBox(width: 8),
                  ],
                  Flexible(
                    child: Text(widget.label, style: textStyle, overflow: TextOverflow.ellipsis),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Small outlined pill for coins, rank and similar counters.
class InfoChip extends StatelessWidget {
  const InfoChip({super.key, required this.text, this.icon, this.coin = false});

  final String text;
  final IconData? icon;

  /// Shows the shiny coin from the road in front of the value.
  final bool coin;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(coin ? 6 : 14, 6, 14, 6),
      decoration: BoxDecoration(
        color: const Color(0x99200810),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Palette.gold, width: 1.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (coin && Sprites.coin != null) ...[
            RawImage(image: Sprites.coin, width: 22, height: 22, filterQuality: FilterQuality.medium),
            const SizedBox(width: 6),
          ] else if (icon != null) ...[
            Icon(icon, size: 16, color: Palette.goldSoft),
            const SizedBox(width: 6),
          ],
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.title(16, color: Palette.goldSoft),
            ),
          ),
        ],
      ),
    );
  }
}

String formatCoins(int value) {
  final s = value.toString();
  final buf = StringBuffer('₨ ');
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) buf.write(',');
    buf.write(s[i]);
  }
  return buf.toString();
}

class StatBar extends StatelessWidget {
  const StatBar({super.key, required this.label, required this.value, this.compare});

  final String label;
  final double value;

  /// Value of the currently equipped item, drawn as a faint marker.
  final double? compare;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          SizedBox(width: 92, child: Text(label, style: AppText.body(14, color: Palette.ivoryDim))),
          Expanded(
            child: LayoutBuilder(builder: (context, c) {
              return Stack(
                children: [
                  Container(
                    height: 8,
                    decoration: BoxDecoration(
                      color: Palette.maroonDeep,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeOutCubic,
                    height: 8,
                    width: c.maxWidth * value,
                    decoration: BoxDecoration(
                      color: Palette.gold,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  if (compare != null)
                    Positioned(
                      left: (c.maxWidth * compare!).clamp(0, c.maxWidth - 2),
                      child: Container(width: 2, height: 8, color: Palette.ivory),
                    ),
                ],
              );
            }),
          ),
        ],
      ),
    );
  }
}

/// Three small stars, filled up to [count].
class StarRow extends StatelessWidget {
  const StarRow({super.key, required this.count, this.size = 16});

  final int count;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < 3; i++)
          Icon(
            i < count ? Icons.star_rounded : Icons.star_outline_rounded,
            size: size,
            color: i < count ? Palette.gold : Palette.maroonLine,
          ),
      ],
    );
  }
}
