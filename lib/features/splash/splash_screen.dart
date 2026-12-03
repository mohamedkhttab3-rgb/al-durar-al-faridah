import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/l10n/strings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/ornaments.dart';
import '../home/home_shell.dart';

/// شاشة البداية: خلفية متدرجة من الأخضر الزمردي الداكن (#063729 → #0D5C46) بزخرفة هندسية خفيفة،
/// والشعار في المنتصف بحركة ظهور ناعمة (تلاشٍ وتكبير)، ثم الانتقال للرئيسية بعد ثانيتين ونصف.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  static const duration = Duration(milliseconds: 2500);

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..forward();

  late final Animation<double> _fade = CurvedAnimation(parent: _controller, curve: Curves.easeOut);
  late final Animation<double> _scale = Tween<double>(begin: 0.82, end: 1.0)
      .animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutBack));

  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(SplashScreen.duration, _goHome);
  }

  void _goHome() {
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 500),
        pageBuilder: (_, __, ___) => const HomeShell(),
        transitionsBuilder: (_, animation, __, child) => FadeTransition(opacity: animation, child: child),
      ),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final size = MediaQuery.sizeOf(context);
    final logo = (size.shortestSide * 0.52).clamp(160.0, 320.0).toDouble();

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF063729), Color(0xFF0D5C46)],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
          child: CustomPaint(
            painter: const IslamicPatternPainter(color: Color(0x1FC9A24B), cell: 64),
            child: Center(
              child: FadeTransition(
                opacity: _fade,
                child: ScaleTransition(
                  scale: _scale,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Image.asset('assets/images/brand_art.png', width: logo, height: logo),
                      const SizedBox(height: 18),
                      const Text(
                        // الاسم بالعربية دائماً (اسم التطبيق)
                        'الدُّرَر الفريدة',
                        textDirection: TextDirection.rtl,
                        style: TextStyle(
                          fontFamily: AppFonts.reading,
                          fontSize: 44,
                          height: 1.4,
                          fontWeight: FontWeight.w700,
                          color: AppColors.gold,
                        ),
                      ),
                      if (!s.isAr)
                        const Text(
                          'Al-Durar Al-Faridah',
                          style: TextStyle(color: AppColors.goldSoft, fontSize: 18, fontWeight: FontWeight.w600),
                        ),
                      const SizedBox(height: 10),
                      Text(
                        s.tagline,
                        style: const TextStyle(color: AppColors.goldSoft, fontSize: 15),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
