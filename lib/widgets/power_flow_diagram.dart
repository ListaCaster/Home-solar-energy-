import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/energy_data.dart';
import '../theme/app_theme.dart';

class PowerFlowDiagram extends StatefulWidget {
  final EnergyData data;

  const PowerFlowDiagram({super.key, required this.data});

  @override
  State<PowerFlowDiagram> createState() => _PowerFlowDiagramState();
}

class _PowerFlowDiagramState extends State<PowerFlowDiagram>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1.05,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final w = constraints.maxWidth;
          final h = constraints.maxHeight;
          const nodeR = 36.0; // node circle radius

          // Node centre positions (fraction of w/h)
          final solar = Offset(w * 0.50, h * 0.06 + nodeR);
          final home = Offset(w * 0.50, h * 0.46);
          final battery = Offset(w * 0.15, h * 0.85);
          final grid = Offset(w * 0.85, h * 0.85);

          final d = widget.data;

          return Stack(
            children: [
              // ── Animated connection lines ──────────────────────────────
              AnimatedBuilder(
                animation: _controller,
                builder: (_, __) => CustomPaint(
                  size: Size(w, h),
                  painter: _FlowLinesPainter(
                    data: d,
                    anim: _controller.value,
                    solar: solar,
                    home: home,
                    battery: battery,
                    grid: grid,
                    nodeR: nodeR,
                  ),
                ),
              ),
              // ── Solar node ────────────────────────────────────────────
              _NodeWidget(
                center: solar,
                radius: nodeR,
                icon: Icons.wb_sunny_rounded,
                color: AppTheme.solar,
                label: 'Solar',
                value: _fmtW(d.pvPowerW),
                active: d.hasSolar,
              ),
              // ── Home node ─────────────────────────────────────────────
              _NodeWidget(
                center: home,
                radius: nodeR,
                icon: Icons.home_rounded,
                color: AppTheme.home,
                label: 'Home',
                value: _fmtW(d.loadPowerW),
                active: d.loadPowerW > 20,
              ),
              // ── Battery node ──────────────────────────────────────────
              _BatteryNode(
                center: battery,
                radius: nodeR,
                data: d,
              ),
              // ── Grid node ─────────────────────────────────────────────
              _NodeWidget(
                center: grid,
                radius: nodeR,
                icon: Icons.electrical_services_rounded,
                color: d.isExportingToGrid ? AppTheme.gridExport : AppTheme.grid,
                label: d.isExportingToGrid ? 'Export' : 'Import',
                value: _fmtW(d.gridPowerW.abs()),
                active: d.gridPowerW.abs() > 20,
              ),
            ],
          );
        },
      ),
    );
  }

  String _fmtW(double w) {
    if (w >= 1000) return '${(w / 1000).toStringAsFixed(2)} kW';
    return '${w.toInt()} W';
  }
}

// ── Node widget ──────────────────────────────────────────────────────────────

class _NodeWidget extends StatelessWidget {
  final Offset center;
  final double radius;
  final IconData icon;
  final Color color;
  final String label;
  final String value;
  final bool active;

  const _NodeWidget({
    required this.center,
    required this.radius,
    required this.icon,
    required this.color,
    required this.label,
    required this.value,
    required this.active,
  });

  @override
  Widget build(BuildContext context) {
    final dim = radius * 2;
    return Positioned(
      left: center.dx - radius,
      top: center.dy - radius,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: dim,
            height: dim,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: active
                  ? color.withOpacity(0.18)
                  : AppTheme.card,
              border: Border.all(
                color: active ? color : AppTheme.border,
                width: 2,
              ),
              boxShadow: active
                  ? [BoxShadow(color: color.withOpacity(0.3), blurRadius: 12)]
                  : null,
            ),
            child: Icon(icon,
                color: active ? color : AppTheme.textMuted, size: radius),
          ),
          const SizedBox(height: 4),
          Text(label,
              style: TextStyle(
                  color: active ? color : AppTheme.textSecondary,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.5)),
          Text(value,
              style: const TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 11,
                  fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}

class _BatteryNode extends StatelessWidget {
  final Offset center;
  final double radius;
  final EnergyData data;

  const _BatteryNode(
      {required this.center, required this.radius, required this.data});

  @override
  Widget build(BuildContext context) {
    final color = data.batterySoc > 50
        ? AppTheme.battery
        : data.batterySoc > 20
            ? AppTheme.batteryMed
            : AppTheme.batteryLow;
    final active = data.batteryPowerW.abs() > 20 || data.batterySoc > 0;
    final dim = radius * 2;
    final direction = data.isBatteryCharging
        ? '↑'
        : data.isBatteryDischarging
            ? '↓'
            : '';

    return Positioned(
      left: center.dx - radius,
      top: center.dy - radius,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            alignment: Alignment.bottomLeft,
            children: [
              Container(
                width: dim,
                height: dim,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: active ? color.withOpacity(0.18) : AppTheme.card,
                  border: Border.all(
                      color: active ? color : AppTheme.border, width: 2),
                  boxShadow: active
                      ? [BoxShadow(color: color.withOpacity(0.3), blurRadius: 12)]
                      : null,
                ),
                child: Icon(Icons.battery_charging_full_rounded,
                    color: active ? color : AppTheme.textMuted, size: radius),
              ),
              if (direction.isNotEmpty)
                Container(
                  width: 16,
                  height: 16,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(direction,
                        style: const TextStyle(
                            fontSize: 9,
                            color: Colors.black,
                            fontWeight: FontWeight.bold)),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text('Battery',
              style: TextStyle(
                  color: active ? color : AppTheme.textSecondary,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.5)),
          Text('${data.batterySoc.toInt()}%',
              style: const TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 11,
                  fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}

// ── Flow lines painter ────────────────────────────────────────────────────────

class _FlowLinesPainter extends CustomPainter {
  final EnergyData data;
  final double anim;
  final Offset solar;
  final Offset home;
  final Offset battery;
  final Offset grid;
  final double nodeR;

  const _FlowLinesPainter({
    required this.data,
    required this.anim,
    required this.solar,
    required this.home,
    required this.battery,
    required this.grid,
    required this.nodeR,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Adjust endpoints to node edges
    Offset edgeFrom(Offset from, Offset to) {
      final dir = (to - from) / (to - from).distance;
      return from + dir * nodeR;
    }

    Offset edgeTo(Offset from, Offset to) {
      final dir = (from - to) / (from - to).distance;
      return to + dir * nodeR;
    }

    // Solar → Home
    _drawLine(
      canvas,
      edgeFrom(solar, home),
      edgeTo(solar, home),
      AppTheme.solar,
      data.hasSolar,
      reverse: false,
      watts: data.pvPowerW,
    );

    // Home ↔ Battery
    final battActive = data.batteryPowerW.abs() > 20;
    _drawLine(
      canvas,
      edgeFrom(home, battery),
      edgeTo(home, battery),
      AppTheme.battery,
      battActive,
      reverse: data.isBatteryDischarging,
      watts: data.batteryPowerW.abs(),
    );

    // Home ↔ Grid
    final gridActive = data.gridPowerW.abs() > 20;
    _drawLine(
      canvas,
      edgeFrom(home, grid),
      edgeTo(home, grid),
      data.isExportingToGrid ? AppTheme.gridExport : AppTheme.grid,
      gridActive,
      reverse: data.isExportingToGrid,
      watts: data.gridPowerW.abs(),
    );
  }

  void _drawLine(
    Canvas canvas,
    Offset from,
    Offset to,
    Color color,
    bool active, {
    required bool reverse,
    required double watts,
  }) {
    final linePaint = Paint()
      ..color = active ? color.withOpacity(0.25) : AppTheme.border.withOpacity(0.4)
      ..strokeWidth = active ? 2.5 : 1.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(from, to, linePaint);

    if (!active) return;

    // Flowing dots
    final dotPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    const dotCount = 3;
    for (int i = 0; i < dotCount; i++) {
      double t = (anim + i / dotCount) % 1.0;
      if (reverse) t = 1.0 - t;
      final pos = Offset.lerp(from, to, t)!;
      final radius = 3.5 + math.sin(t * math.pi) * 1.5; // vary size along path
      canvas.drawCircle(pos, radius, dotPaint);
    }

    // Watt label at midpoint
    final mid = Offset.lerp(from, to, 0.5)!;
    final label = watts >= 1000
        ? '${(watts / 1000).toStringAsFixed(1)}kW'
        : '${watts.toInt()}W';
    _drawLabel(canvas, mid, label, color);
  }

  void _drawLabel(Canvas canvas, Offset center, String text, Color color) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    // Background pill
    final padding = const EdgeInsets.symmetric(horizontal: 5, vertical: 2);
    final bgRect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: center,
        width: tp.width + padding.horizontal + 2,
        height: tp.height + padding.vertical,
      ),
      const Radius.circular(6),
    );
    canvas.drawRRect(
        bgRect,
        Paint()
          ..color = AppTheme.background.withOpacity(0.85)
          ..style = PaintingStyle.fill);

    tp.paint(
        canvas,
        center -
            Offset(tp.width / 2, tp.height / 2));
  }

  @override
  bool shouldRepaint(_FlowLinesPainter old) =>
      old.anim != anim || old.data != data;
}
