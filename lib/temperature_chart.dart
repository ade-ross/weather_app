import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';

// One line of the chart: its values, its color and its name (for the legend)
class ChartSeries {
  final List<double> values;
  final Color color;
  final String label;
  const ChartSeries({required this.values, required this.color, required this.label});
}

// A line chart drawn by hand with CustomPaint: no chart package needed.
// x axis = labels (hours or days), y axis = temperature in °C.
class TemperatureChart extends StatelessWidget {
  final String title;
  final List<ChartSeries> series;
  final List<String> xLabels;
  final int labelEvery; // show one x label every N points (avoids overlapping)

  const TemperatureChart({
    super.key,
    required this.title,
    required this.series,
    required this.xLabels,
    this.labelEvery = 1,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
        const SizedBox(height: 12),
        SizedBox(
          height: 180,
          width: double.infinity,
          child: CustomPaint(
            painter: _ChartPainter(series, xLabels, labelEvery),
          ),
        ),
        if (series.length > 1) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 16,
            alignment: WrapAlignment.center,
            children: [
              for (final s in series)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.circle, size: 10, color: s.color),
                    const SizedBox(width: 4),
                    Text(s.label, style: const TextStyle(fontSize: 12)),
                  ],
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class _ChartPainter extends CustomPainter {
  final List<ChartSeries> series;
  final List<String> xLabels;
  final int labelEvery;

  _ChartPainter(this.series, this.xLabels, this.labelEvery);

  @override
  void paint(Canvas canvas, Size size) {
    final all = [for (final s in series) ...s.values];
    if (all.isEmpty || xLabels.isEmpty) return;

    // the drawing area, leaving room for the labels on the left and bottom
    final area = Rect.fromLTRB(36, 8, size.width - 8, size.height - 22);

    // y range: rounded, and at least 4 degrees tall so a flat day isn't a zigzag
    var low = all.reduce(math.min).floorToDouble();
    var high = all.reduce(math.max).ceilToDouble();
    if (high - low < 4) {
      final middle = (high + low) / 2;
      low = (middle - 2).floorToDouble();
      high = (middle + 2).ceilToDouble();
    }

    final n = xLabels.length;
    double xAt(int i) => n == 1 ? area.center.dx : area.left + area.width * i / (n - 1);
    double yAt(double v) => area.bottom - (v - low) / (high - low) * area.height;

    // horizontal grid lines + temperature labels
    final grid = Paint()
      ..color = Colors.white24
      ..strokeWidth = 1;
    for (var step = 0; step <= 4; step++) {
      final value = low + (high - low) * step / 4;
      final y = yAt(value);
      canvas.drawLine(Offset(area.left, y), Offset(area.right, y), grid);
      _label(canvas, '${value.round()}°', Offset(area.left - 6, y), rightAligned: true);
    }

    // x labels (hours or days)
    for (var i = 0; i < n; i += labelEvery) {
      _label(canvas, xLabels[i], Offset(xAt(i), area.bottom + 12));
    }

    // one line + dots per series
    for (final s in series) {
      final path = Path();
      for (var i = 0; i < s.values.length && i < n; i++) {
        final point = Offset(xAt(i), yAt(s.values[i]));
        if (i == 0) {
          path.moveTo(point.dx, point.dy);
        } else {
          path.lineTo(point.dx, point.dy);
        }
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = s.color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..strokeJoin = StrokeJoin.round,
      );
      final dot = Paint()..color = s.color;
      for (var i = 0; i < s.values.length && i < n; i++) {
        canvas.drawCircle(Offset(xAt(i), yAt(s.values[i])), 3, dot);
      }
    }
  }

  // Draws a small text centered on `at` (or ending at `at` if rightAligned)
  void _label(Canvas canvas, String text, Offset at, {bool rightAligned = false}) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: const TextStyle(color: Colors.white70, fontSize: 10)),
      textDirection: TextDirection.ltr,
    )..layout();
    final dx = rightAligned ? at.dx - painter.width : at.dx - painter.width / 2;
    painter.paint(canvas, Offset(dx, at.dy - painter.height / 2));
    painter.dispose();
  }

  // Called when the widget is rebuilt with a new painter: "must I redraw?"
  // The chart is cheap to draw, so always yes.
  @override
  bool shouldRepaint(covariant _ChartPainter old) => true;
}
