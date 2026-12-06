import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:sensors_plus/sensors_plus.dart';

import '../../core/l10n/strings.dart';
import '../../core/prayer/adhan/adhan_base.dart';
import '../../core/services/web/web_compass.dart';
import '../../core/theme/app_theme.dart';
import '../prayer/location_picker_screen.dart';
import '../prayer/prayer_controller.dart';

/// بوصلة القبلة: اتجاه الكعبة من موقعك (محسوب دون إنترنت) مع اتجاه الجهاز من حسّاسَي
/// المغناطيس والتسارع.
class QiblaScreen extends StatefulWidget {
  const QiblaScreen({super.key});

  @override
  State<QiblaScreen> createState() => _QiblaScreenState();
}

class _QiblaScreenState extends State<QiblaScreen> {
  StreamSubscription<AccelerometerEvent>? _acc;
  StreamSubscription<MagnetometerEvent>? _mag;
  StreamSubscription<double>? _web; // بوصلة المتصفح (نسخة الويب)
  bool _webStarted = false;
  List<double>? _g; // متوسط الجاذبية (مُنعَّم)
  List<double>? _m; // متوسط المجال المغناطيسي (مُنعَّم)
  double? _heading; // اتجاه الجهاز بالدرجات من الشمال المغناطيسي
  bool _noSensor = false;
  bool _wasAligned = false;
  Timer? _timeout;

  @override
  void initState() {
    super.initState();
    // في المتصفح: تبدأ البوصلة بضغطة من المستخدم (شرط سفاري الآيفون لإذن الحسّاسات)
    if (kIsWeb) return;
    const period = Duration(milliseconds: 60);
    try {
      _acc = accelerometerEventStream(samplingPeriod: period).listen((e) {
        _g = _lowPass([e.x, e.y, e.z], _g);
        _update();
      }, onError: (_) => _markNoSensor());
      _mag = magnetometerEventStream(samplingPeriod: period).listen((e) {
        _m = _lowPass([e.x, e.y, e.z], _m);
        _update();
      }, onError: (_) => _markNoSensor());
    } catch (_) {
      _noSensor = true;
    }
    _timeout = Timer(const Duration(seconds: 3), () {
      if (_heading == null) _markNoSensor();
    });
  }

  Future<void> _startWebCompass() async {
    setState(() {
      _webStarted = true;
      _noSensor = false;
    });
    if (!await requestWebCompass()) {
      _markNoSensor();
      return;
    }
    _web = webCompassHeading().listen(_setHeading, onError: (_) => _markNoSensor());
    _timeout?.cancel();
    _timeout = Timer(const Duration(seconds: 4), () {
      if (_heading == null) _markNoSensor();
    });
  }

  void _markNoSensor() {
    if (mounted) setState(() => _noSensor = true);
  }

  @override
  void dispose() {
    _acc?.cancel();
    _mag?.cancel();
    _web?.cancel();
    _timeout?.cancel();
    super.dispose();
  }

  static List<double> _lowPass(List<double> input, List<double>? prev) {
    if (prev == null) return input;
    const a = 0.15;
    return [for (var i = 0; i < 3; i++) prev[i] + a * (input[i] - prev[i])];
  }

  /// الاتجاه من مصفوفة الدوران (نفس طريقة SensorManager.getRotationMatrix في أندرويد).
  void _update() {
    final g = _g;
    final m = _m;
    if (g == null || m == null) return;
    final ax = g[0], ay = g[1], az = g[2];
    final ex = m[0], ey = m[1], ez = m[2];
    var hx = ey * az - ez * ay;
    var hy = ez * ax - ex * az;
    var hz = ex * ay - ey * ax;
    final normH = math.sqrt(hx * hx + hy * hy + hz * hz);
    final normA = math.sqrt(ax * ax + ay * ay + az * az);
    if (normH < 0.1 || normA < 0.1) return;
    hx /= normH;
    hy /= normH;
    hz /= normH;
    final nax = ax / normA, nay = ay / normA, naz = az / normA;
    final my = naz * hx - nax * hz;
    final deg = math.atan2(hy, my) * 180 / math.pi;
    _setHeading((deg + 360) % 360);
  }

  /// يحدّث الاتجاه مع تنعيم دائري.
  void _setHeading(double deg) {
    final prev = _heading;
    // تنعيم دائري لتجنب القفز عند 0/360
    if (prev != null) {
      var diff = deg - prev;
      if (diff > 180) diff -= 360;
      if (diff < -180) diff += 360;
      deg = (prev + diff * 0.35 + 360) % 360;
    }
    if (!mounted) return;
    setState(() {
      _heading = deg;
      _noSensor = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final c = context.watch<PrayerController>();
    final theme = Theme.of(context);

    if (!c.hasLocation) {
      return Scaffold(
        appBar: AppBar(title: Text(s.qiblaTitle)),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.location_off_rounded, size: 56, color: AppColors.gold),
                const SizedBox(height: 12),
                Text(s.qiblaNeedsLocation, textAlign: TextAlign.center),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: () => Navigator.of(context)
                      .push(MaterialPageRoute<void>(builder: (_) => const LocationPickerScreen())),
                  icon: const Icon(Icons.my_location_rounded),
                  label: Text(s.location),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final qibla = Qibla(Coordinates(c.latitude, c.longitude)).direction; // من الشمال الحقيقي
    final heading = _heading;
    double? diff;
    if (heading != null) {
      diff = (qibla - heading + 540) % 360 - 180; // -180..180
    }
    final aligned = diff != null && diff.abs() <= 4;
    if (aligned && !_wasAligned) HapticFeedback.mediumImpact();
    _wasAligned = aligned;

    return Scaffold(
      appBar: AppBar(title: Text(s.qiblaTitle)),
      body: LayoutBuilder(builder: (context, box) {
        final size = math.min(box.maxWidth - 48, box.maxHeight * 0.58).clamp(200.0, 420.0).toDouble();
        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          children: [
            Text(
              c.place,
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
            ),
            const SizedBox(height: 4),
            Text(
              s.qiblaBearing(qibla.round()),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 18),
            Center(
              child: SizedBox(
                width: size,
                height: size,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // القرص يدور عكس اتجاه الجهاز فيبقى الشمال نحو الشمال
                    Transform.rotate(
                      angle: -(heading ?? 0) * math.pi / 180,
                      child: CustomPaint(
                        size: Size.square(size),
                        painter: _DialPainter(
                          qibla: qibla,
                          dark: theme.brightness == Brightness.dark,
                          labels: s.isAr ? const ['ش', 'ق', 'ج', 'غ'] : const ['N', 'E', 'S', 'W'],
                          aligned: aligned,
                        ),
                      ),
                    ),
                    // مؤشر أعلى الجهاز
                    Positioned(
                      top: 0,
                      child: Icon(
                        Icons.arrow_drop_down_rounded,
                        size: 44,
                        color: aligned ? Colors.green.shade600 : theme.colorScheme.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            if (kIsWeb && !_webStarted)
              Center(
                child: FilledButton.icon(
                  onPressed: _startWebCompass,
                  icon: const Icon(Icons.explore_rounded),
                  label: Text(s.qiblaStart),
                ),
              )
            else if (_noSensor && heading == null)
              Text(s.qiblaNoSensor, textAlign: TextAlign.center, style: TextStyle(color: theme.colorScheme.error))
            else if (heading == null)
              const Center(child: CircularProgressIndicator())
            else
              AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: (aligned ? Colors.green : AppColors.gold).withAlpha(36),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  aligned ? s.qiblaAligned : s.qiblaTurn(diff!.round()),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: aligned ? Colors.green.shade700 : null,
                  ),
                ),
              ),
            const SizedBox(height: 14),
            Text(s.qiblaTips, style: theme.textTheme.bodySmall?.copyWith(height: 1.7)),
          ],
        );
      }),
    );
  }
}

class _DialPainter extends CustomPainter {
  _DialPainter({required this.qibla, required this.dark, required this.labels, required this.aligned});

  final double qibla;
  final bool dark;
  final List<String> labels;
  final bool aligned;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    final ink = dark ? const Color(0xFFE8E2D4) : const Color(0xFF1B2B26);

    canvas.drawCircle(c, r, Paint()..color = dark ? const Color(0xFF16211E) : const Color(0xFFF7F1E2));
    canvas.drawCircle(
      c,
      r - 2,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = AppColors.gold,
    );

    // التدريج
    for (var i = 0; i < 360; i += 5) {
      final a = (i - 90) * math.pi / 180;
      final len = i % 90 == 0 ? 16.0 : (i % 30 == 0 ? 11.0 : 6.0);
      final p1 = c + Offset(math.cos(a), math.sin(a)) * (r - 8);
      final p2 = c + Offset(math.cos(a), math.sin(a)) * (r - 8 - len);
      canvas.drawLine(p1, p2, Paint()
        ..color = ink.withAlpha(i % 30 == 0 ? 220 : 120)
        ..strokeWidth = i % 90 == 0 ? 2.4 : 1.2);
    }

    // الجهات
    for (var k = 0; k < 4; k++) {
      final a = (k * 90 - 90) * math.pi / 180;
      final pos = c + Offset(math.cos(a), math.sin(a)) * (r - 40);
      final tp = TextPainter(
        text: TextSpan(
          text: labels[k],
          style: TextStyle(
            color: k == 0 ? const Color(0xFFC62828) : ink,
            fontSize: 20,
            fontWeight: FontWeight.w800,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      canvas.save();
      canvas.translate(pos.dx, pos.dy);
      canvas.rotate(k * math.pi / 2);
      tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
      canvas.restore();
    }

    // سهم القبلة
    final qa = (qibla - 90) * math.pi / 180;
    final dir = Offset(math.cos(qa), math.sin(qa));
    final normal = Offset(-dir.dy, dir.dx);
    final tip = c + dir * (r - 30);
    final arrow = Path()
      ..moveTo(tip.dx, tip.dy)
      ..lineTo((c + normal * 12).dx, (c + normal * 12).dy)
      ..lineTo((c - dir * 22).dx, (c - dir * 22).dy)
      ..lineTo((c - normal * 12).dx, (c - normal * 12).dy)
      ..close();
    final color = aligned ? Colors.green.shade600 : AppColors.emerald;
    canvas.drawPath(arrow, Paint()..color = color);
    canvas.drawCircle(c, 7, Paint()..color = AppColors.gold);

    // رمز الكعبة عند طرف السهم
    final kaaba = c + dir * (r - 18);
    final rect = Rect.fromCenter(center: kaaba, width: 22, height: 22);
    canvas.drawRRect(RRect.fromRectAndRadius(rect, const Radius.circular(3)), Paint()..color = Colors.black);
    canvas.drawRect(
      Rect.fromLTWH(rect.left, rect.top + 5, rect.width, 3.5),
      Paint()..color = AppColors.gold,
    );
  }

  @override
  bool shouldRepaint(covariant _DialPainter old) =>
      old.qibla != qibla || old.dark != dark || old.aligned != aligned;
}
