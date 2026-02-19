import 'dart:math' as math;

import 'package:flutter/material.dart';

class PinWidget extends StatelessWidget {
  final double size;
  final int x;
  final int y;
  final List<String?> labels;
  final TextStyle? labelStyle;
  final double? labelFontSize;
  final Widget? child;
  final int selectedIndex;
  final double borderWidth;
  final Color borderBackgroundColor;
  final List<Color> fillColors;
  final Map<int, int> batteryLevels;

  const PinWidget({
    super.key,
    this.size = 48,
    this.x = 0,
    this.y = 1,
    this.labels = const ["blue", "green", "dark", "red"],
    this.labelStyle,
    this.labelFontSize,
    this.child,
    this.selectedIndex = 0,
    this.borderWidth = 3,
    this.borderBackgroundColor = Colors.black26,
    this.fillColors = const [
      Color.fromARGB(255, 0, 89, 243),
      Colors.green,
      Color.fromARGB(255, 10, 1, 94),
      Color.fromARGB(255, 114, 8, 1),
    ],
    this.batteryLevels = const {},
  });

  @override
  Widget build(BuildContext context) {
    final fillPercent = (y == 0) ? 0.0 : (x / y).clamp(0.0, 1.0);
    final index = selectedIndex.clamp(0, 3);
    final selectedLabel = index < labels.length ? labels[index] : null;
    final selectedFillColor = index < fillColors.length
        ? fillColors[index]
        : fillColors.first;
    final circleSize = size * 0.72;
    final effectiveFontSize = labelFontSize ?? circleSize * 0.2;
    final labelWidget =
        child ??
        (selectedLabel == null
            ? null
            : Text(
                selectedLabel,
                maxLines: 1,
                overflow: TextOverflow.fade,
                textAlign: TextAlign.center,
                style:
                    labelStyle ??
                    TextStyle(
                      fontSize: effectiveFontSize,
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
              ));

    return RepaintBoundary(
      child: SizedBox(
        width: size,
        height: size + size * 0.28 * 0.6,
        child: CustomPaint(
          painter: _PinPainter(
            fillPercent: fillPercent,
            strokeWidth: borderWidth,
            backgroundColor: borderBackgroundColor,
            fillColor: selectedFillColor,
          ),
          child: Align(
            alignment: Alignment.topCenter,
            child: SizedBox(
              width: circleSize,
              height: circleSize,
              child: Center(child: labelWidget),
            ),
          ),
        ),
      ),
    );
  }
}

class _PinPainter extends CustomPainter {
  final double fillPercent;
  final double strokeWidth;
  final Color backgroundColor;
  final Color fillColor;
  final Paint _fillPaint;
  final Paint _bgPaint;
  final Paint _fgPaint;
  Size? _cachedSize;
  Path? _trianglePath;
  Rect? _arcRect;
  Offset? _circleCenter;
  double? _radius;

  _PinPainter({
    required this.fillPercent,
    required this.strokeWidth,
    required this.backgroundColor,
    required this.fillColor,
  }) : _fillPaint = Paint()
         ..color = fillColor
         ..style = PaintingStyle.fill,
       _bgPaint = Paint()
         ..color = backgroundColor
         ..style = PaintingStyle.stroke
         ..strokeWidth = strokeWidth,
       _fgPaint = Paint()
         ..color = fillColor
         ..style = PaintingStyle.stroke
         ..strokeWidth = strokeWidth + 2
         ..strokeCap = StrokeCap.round;

  @override
  void paint(Canvas canvas, Size size) {
    if (_cachedSize != size) {
      final baseSize = size.width;
      final circleSize = baseSize * 0.72;
      final triangleHeight = baseSize * 0.28;
      final triangleWidth = circleSize * 0.6;
      final triangleTop = circleSize - triangleHeight * 0.35;
      _circleCenter = Offset(baseSize / 2, circleSize / 2);
      _radius = (circleSize - strokeWidth) / 2;
      _arcRect = Rect.fromCircle(center: _circleCenter!, radius: _radius!);
      _trianglePath = Path()
        ..moveTo(baseSize / 2, triangleTop + triangleHeight)
        ..lineTo((baseSize - triangleWidth) / 2, triangleTop)
        ..lineTo((baseSize + triangleWidth) / 2, triangleTop)
        ..close();
      _cachedSize = size;
    }

    canvas.drawPath(_trianglePath!, _fillPaint);
    canvas.drawCircle(_circleCenter!, _radius!, _fillPaint);
    canvas.drawCircle(_circleCenter!, _radius!, _bgPaint);

    final clamped = fillPercent.clamp(0.0, 1.0);
    if (clamped > 0) {
      final sweep = 2 * math.pi * clamped;
      canvas.drawArc(_arcRect!, -math.pi / 2, sweep, false, _fgPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _PinPainter oldDelegate) {
    return oldDelegate.fillPercent != fillPercent ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.backgroundColor != backgroundColor ||
        oldDelegate.fillColor != fillColor;
  }
}
