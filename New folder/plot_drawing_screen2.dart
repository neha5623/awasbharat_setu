import 'package:flutter/material.dart';
import 'dart:math' as math;

class PlotDrawingScreen extends StatefulWidget {
  const PlotDrawingScreen({super.key});

  @override
  State<PlotDrawingScreen> createState() => _PlotDrawingScreenState();
}

class _PlotDrawingScreenState extends State<PlotDrawingScreen> {
  final List<LineSegment> lines = [];
  Offset? startPoint;
  Offset? currentDragPoint;
  int? selectedLineIndex;
  int? selectedPointIndex;
  bool isDraggingPoint = false;
  double calculatedArea = 0.0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Draw Plot Layout"),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_forever),
            onPressed: _clearAll,
            tooltip: "Clear All",
          ),
        ],
      ),
      body: Column(
        children: [
          // Instructions Card
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            color: Colors.blue.shade50,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "Instructions:",
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                ),
                const SizedBox(height: 4),
                const Text("• Tap and drag to draw straight lines",
                    style: TextStyle(fontSize: 12)),
                const Text("• Tap a line to set its actual dimension",
                    style: TextStyle(fontSize: 12)),
                const Text("• Tap and hold a point to move it",
                    style: TextStyle(fontSize: 12)),
                const Text("• Complete the shape to calculate area",
                    style: TextStyle(fontSize: 12)),
              ],
            ),
          ),

          // Area Display
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            color: Colors.indigo.shade50,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  "Calculated Area:",
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                Text(
                  "${calculatedArea.toStringAsFixed(2)} sq.ft",
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.indigo,
                  ),
                ),
              ],
            ),
          ),

          // Canvas Area
          Expanded(
            child: GestureDetector(
              onPanStart: _handlePanStart,
              onPanUpdate: _handlePanUpdate,
              onPanEnd: _handlePanEnd,
              onLongPressStart: _handleLongPressStart,
              onTapUp: _handleTapUp,
              child: Container(
                color: Colors.grey.shade100,
                child: CustomPaint(
                  painter: PlotPainter(
                    lines: lines,
                    startPoint: startPoint,
                    currentDragPoint: currentDragPoint,
                    selectedLineIndex: selectedLineIndex,
                  ),
                  size: Size.infinite,
                ),
              ),
            ),
          ),

          // Action Buttons
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: lines.isNotEmpty ? _undoLastLine : null,
                    icon: const Icon(Icons.undo),
                    label: const Text("Undo Last"),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orange,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _canCalculateArea() ? _proceedToNextScreen : null,
                    icon: const Icon(Icons.arrow_forward),
                    label: const Text("Continue"),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.indigo,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _handlePanStart(DragStartDetails details) {
    if (isDraggingPoint) return;

    setState(() {
      startPoint = details.localPosition;
      currentDragPoint = details.localPosition;
    });
  }

  void _handlePanUpdate(DragUpdateDetails details) {
    if (isDraggingPoint && selectedPointIndex != null) {
      setState(() {
        if (selectedLineIndex != null) {
          // Move the point
          if (selectedPointIndex == 0) {
            lines[selectedLineIndex!].start = details.localPosition;
          } else {
            lines[selectedLineIndex!].end = details.localPosition;
          }
          _recalculateArea();
        }
      });
    } else {
      setState(() {
        currentDragPoint = details.localPosition;
      });
    }
  }

  void _handlePanEnd(DragEndDetails details) {
    if (isDraggingPoint) {
      setState(() {
        isDraggingPoint = false;
        selectedPointIndex = null;
        selectedLineIndex = null;
      });
      return;
    }

    if (startPoint != null && currentDragPoint != null) {
      final distance = (startPoint! - currentDragPoint!).distance;

      // Only add line if it's long enough (minimum 20 pixels)
      if (distance > 20) {
        setState(() {
          lines.add(LineSegment(
            start: startPoint!,
            end: currentDragPoint!,
          ));
          startPoint = null;
          currentDragPoint = null;
          _recalculateArea();
        });
      } else {
        setState(() {
          startPoint = null;
          currentDragPoint = null;
        });
      }
    }
  }

  void _handleLongPressStart(LongPressStartDetails details) {
    // Check if we're near any point
    for (int i = 0; i < lines.length; i++) {
      if ((lines[i].start - details.localPosition).distance < 20) {
        setState(() {
          selectedLineIndex = i;
          selectedPointIndex = 0;
          isDraggingPoint = true;
        });
        return;
      }
      if ((lines[i].end - details.localPosition).distance < 20) {
        setState(() {
          selectedLineIndex = i;
          selectedPointIndex = 1;
          isDraggingPoint = true;
        });
        return;
      }
    }
  }

  void _handleTapUp(TapUpDetails details) {
    // Check if tap is on a line
    for (int i = 0; i < lines.length; i++) {
      if (_isPointNearLine(details.localPosition, lines[i])) {
        _showDimensionDialog(i);
        return;
      }
    }
  }

  bool _isPointNearLine(Offset point, LineSegment line) {
    const threshold = 15.0;

    // Calculate distance from point to line segment
    final lineLength = (line.end - line.start).distance;
    if (lineLength == 0) return false;

    final t = math.max(
      0,
      math.min(
        1,
        ((point.dx - line.start.dx) * (line.end.dx - line.start.dx) +
            (point.dy - line.start.dy) * (line.end.dy - line.start.dy)) /
            (lineLength * lineLength),
      ),
    );

    final projection = Offset(
      line.start.dx + t * (line.end.dx - line.start.dx),
      line.start.dy + t * (line.end.dy - line.start.dy),
    );

    return (point - projection).distance < threshold;
  }

  void _showDimensionDialog(int lineIndex) {
    final TextEditingController controller = TextEditingController(
      text: lines[lineIndex].actualLength?.toStringAsFixed(2) ?? '',
    );

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Set Line Dimension"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text("Enter the actual length of this line:"),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: "Length (feet)",
                border: OutlineInputBorder(),
                suffixText: "ft",
              ),
              autofocus: true,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              if (lines[lineIndex].actualLength != null) {
                setState(() {
                  lines[lineIndex].actualLength = null;
                  _recalculateArea();
                });
              }
              Navigator.pop(context);
            },
            child: const Text("Clear"),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () {
              final value = double.tryParse(controller.text);
              if (value != null && value > 0) {
                setState(() {
                  lines[lineIndex].actualLength = value;
                  selectedLineIndex = lineIndex;
                  _recalculateArea();
                });
                Navigator.pop(context);
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text("Please enter a valid number")),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.indigo,
              foregroundColor: Colors.white,
            ),
            child: const Text("Set"),
          ),
        ],
      ),
    );
  }

  void _recalculateArea() {
    if (lines.length < 3) {
      calculatedArea = 0.0;
      return;
    }

    // Check if we have a closed shape
    if (!_isShapeClosed()) {
      calculatedArea = 0.0;
      return;
    }

    // Calculate scale factor from pixel dimensions to actual dimensions
    double? scaleFactor = _calculateScaleFactor();

    if (scaleFactor == null) {
      // Use pixel-based area if no dimensions are set
      calculatedArea = _calculatePixelArea();
      return;
    }

    // Calculate actual area using scale factor
    final pixelArea = _calculatePixelArea();
    calculatedArea = pixelArea * scaleFactor * scaleFactor;
  }

  bool _isShapeClosed() {
    if (lines.length < 3) return false;

    // Check if the last point connects to the first point
    const threshold = 30.0;
    final firstPoint = lines.first.start;
    final lastPoint = lines.last.end;

    return (firstPoint - lastPoint).distance < threshold;
  }

  double? _calculateScaleFactor() {
    // Find the first line with an actual dimension set
    for (var line in lines) {
      if (line.actualLength != null) {
        final pixelLength = (line.end - line.start).distance;
        if (pixelLength > 0) {
          return line.actualLength! / pixelLength;
        }
      }
    }
    return null;
  }

  double _calculatePixelArea() {
    if (lines.length < 3) return 0.0;

    // Use Shoelace formula to calculate polygon area
    List<Offset> points = [];
    points.add(lines.first.start);
    for (var line in lines) {
      points.add(line.end);
    }

    double area = 0.0;
    for (int i = 0; i < points.length - 1; i++) {
      area += points[i].dx * points[i + 1].dy;
      area -= points[i + 1].dx * points[i].dy;
    }

    return (area.abs() / 2.0);
  }

  bool _canCalculateArea() {
    return lines.length >= 3 &&
        _isShapeClosed() &&
        calculatedArea > 0 &&
        _hasAtLeastOneDimension();
  }

  bool _hasAtLeastOneDimension() {
    return lines.any((line) => line.actualLength != null);
  }

  void _undoLastLine() {
    if (lines.isNotEmpty) {
      setState(() {
        lines.removeLast();
        _recalculateArea();
      });
    }
  }

  void _clearAll() {
    setState(() {
      lines.clear();
      startPoint = null;
      currentDragPoint = null;
      selectedLineIndex = null;
      calculatedArea = 0.0;
    });
  }

  void _proceedToNextScreen() {
    if (_canCalculateArea()) {
      // Navigate to the 2D Layout screen with the calculated area
      Navigator.pop(context, calculatedArea);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            "Please complete the shape and set at least one dimension",
          ),
        ),
      );
    }
  }
}

class LineSegment {
  Offset start;
  Offset end;
  double? actualLength;

  LineSegment({
    required this.start,
    required this.end,
    this.actualLength,
  });

  double get pixelLength => (end - start).distance;
}

class PlotPainter extends CustomPainter {
  final List<LineSegment> lines;
  final Offset? startPoint;
  final Offset? currentDragPoint;
  final int? selectedLineIndex;

  PlotPainter({
    required this.lines,
    this.startPoint,
    this.currentDragPoint,
    this.selectedLineIndex,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Draw grid
    _drawGrid(canvas, size);

    // Draw completed lines
    for (int i = 0; i < lines.length; i++) {
      _drawLine(canvas, lines[i], i == selectedLineIndex);
    }

    // Draw current line being drawn
    if (startPoint != null && currentDragPoint != null) {
      final paint = Paint()
        ..color = Colors.blue.withOpacity(0.5)
        ..strokeWidth = 2.0
        ..style = PaintingStyle.stroke;

      canvas.drawLine(startPoint!, currentDragPoint!, paint);
      _drawPoint(canvas, startPoint!);
      _drawPoint(canvas, currentDragPoint!);
    }
  }

  void _drawGrid(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.grey.shade300
      ..strokeWidth = 0.5;

    const gridSpacing = 50.0;

    // Vertical lines
    for (double x = 0; x < size.width; x += gridSpacing) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }

    // Horizontal lines
    for (double y = 0; y < size.height; y += gridSpacing) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  void _drawLine(Canvas canvas, LineSegment line, bool isSelected) {
    final paint = Paint()
      ..color = isSelected ? Colors.green : Colors.indigo
      ..strokeWidth = isSelected ? 4.0 : 3.0
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(line.start, line.end, paint);

    // Draw points at ends
    _drawPoint(canvas, line.start);
    _drawPoint(canvas, line.end);

    // Draw dimension label if set
    if (line.actualLength != null) {
      _drawDimensionLabel(canvas, line);
    }
  }

  void _drawPoint(Canvas canvas, Offset point) {
    final paint = Paint()
      ..color = Colors.red
      ..style = PaintingStyle.fill;

    canvas.drawCircle(point, 6, paint);

    final borderPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    canvas.drawCircle(point, 6, borderPaint);
  }

  void _drawDimensionLabel(Canvas canvas, LineSegment line) {
    final midPoint = Offset(
      (line.start.dx + line.end.dx) / 2,
      (line.start.dy + line.end.dy) / 2,
    );

    final textSpan = TextSpan(
      text: "${line.actualLength!.toStringAsFixed(1)} ft",
      style: const TextStyle(
        color: Colors.white,
        fontSize: 12,
        fontWeight: FontWeight.bold,
      ),
    );

    final textPainter = TextPainter(
      text: textSpan,
      textDirection: TextDirection.ltr,
    );

    textPainter.layout();

    // Draw background rectangle
    final rect = Rect.fromCenter(
      center: midPoint,
      width: textPainter.width + 12,
      height: textPainter.height + 8,
    );

    final bgPaint = Paint()
      ..color = Colors.indigo
      ..style = PaintingStyle.fill;

    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(4)),
      bgPaint,
    );

    // Draw text
    textPainter.paint(
      canvas,
      Offset(
        midPoint.dx - textPainter.width / 2,
        midPoint.dy - textPainter.height / 2,
      ),
    );
  }

  @override
  bool shouldRepaint(PlotPainter oldDelegate) {
    return oldDelegate.lines != lines ||
        oldDelegate.startPoint != startPoint ||
        oldDelegate.currentDragPoint != currentDragPoint ||
        oldDelegate.selectedLineIndex != selectedLineIndex;
  }
}