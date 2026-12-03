import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';

import '../../../core/l10n/strings.dart';
import '../../../core/services/share_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/keep_awake.dart';
import '../../../core/widgets/ornaments.dart';
import '../../../core/widgets/share_image_screen.dart';
import '../../settings/settings_controller.dart';
import '../data/azkar_models.dart';
import '../data/azkar_repository.dart';

/// شاشة قراءة وتكرار الأذكار: بطاقة لكل ذكر وعدّاد ينقص بالضغط،
/// مع اهتزاز خفيف، وانتقال تلقائي للذكر التالي، وحفظ التقدم اليومي.
class AzkarReaderScreen extends StatefulWidget {
  const AzkarReaderScreen({super.key, required this.session, this.initialIndex});

  final AzkarSession session;

  /// الذكر الذي يُفتح عنده (من البحث أو المفضلة).
  final int? initialIndex;

  @override
  State<AzkarReaderScreen> createState() => _AzkarReaderScreenState();
}

class _AzkarReaderScreenState extends State<AzkarReaderScreen> {
  final _scroll = ItemScrollController();
  late List<int> _remaining;
  bool _celebrated = false;

  List<Zikr> get _items => widget.session.category.items;
  int get _offset => widget.session.hasNote ? 1 : 0; // عنصر الملاحظة أعلى القائمة

  @override
  void initState() {
    super.initState();
    _remaining = context.read<AzkarRepository>().loadProgress(widget.session);
    _celebrated = _remaining.every((r) => r == 0);
  }

  int get _doneCount => [for (var i = 0; i < _items.length; i++) if (_remaining[i] == 0) i].length;

  void _tap(int i) {
    if (_remaining[i] == 0) return;
    setState(() => _remaining[i]--);
    context.read<AzkarRepository>().saveProgress(widget.session, _remaining);

    if (_remaining[i] > 0) {
      HapticFeedback.lightImpact(); // اهتزاز خفيف مع كل ضغطة
      return;
    }

    HapticFeedback.vibrate(); // اهتزاز مختلف عند اكتمال الذكر
    final next = _nextIncomplete(i);
    if (next != null) {
      Future.delayed(const Duration(milliseconds: 350), () {
        if (!mounted || !_scroll.isAttached) return;
        _scroll.scrollTo(
          index: next + _offset,
          duration: const Duration(milliseconds: 450),
          curve: Curves.easeInOut,
          alignment: 0.02,
        );
      });
    } else if (!_celebrated) {
      _celebrated = true;
      _showCompleted();
    }
  }

  int? _nextIncomplete(int from) {
    for (var k = 1; k <= _items.length; k++) {
      final j = (from + k) % _items.length;
      if (_remaining[j] > 0) return j;
    }
    return null;
  }

  Future<void> _showCompleted() async {
    final s = S.of(context);
    final again = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        icon: const Icon(Icons.check_circle_rounded, color: AppColors.gold, size: 48),
        title: Text(s.completedTitle(widget.session.title(s))),
        content: Text(s.mayAllahAccept, textAlign: TextAlign.center),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialog, true), child: Text(s.startAgain)),
          FilledButton(onPressed: () => Navigator.pop(dialog, false), child: Text(s.ok)),
        ],
      ),
    );
    if (again == true) await _reset();
  }

  Future<void> _reset() async {
    await context.read<AzkarRepository>().resetProgress(widget.session);
    if (!mounted) return;
    setState(() {
      _remaining = _items.map((z) => z.count).toList();
      _celebrated = false;
    });
    if (_scroll.isAttached) _scroll.jumpTo(index: 0);
  }

  Future<void> _confirmReset() async {
    final s = S.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(s.resetCounters),
        content: Text(s.resetConfirm(widget.session.title(s))),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialog, false), child: Text(s.cancel)),
          FilledButton(onPressed: () => Navigator.pop(dialog, true), child: Text(s.reset)),
        ],
      ),
    );
    if (ok == true) await _reset();
  }

  String _shareText(Zikr z, S s) {
    final b = StringBuffer(z.text);
    if (!s.isAr && z.textEn.isNotEmpty) b.write('\n\n${z.textEn}');
    b
      ..write('\n\n(${s.sayTimes(z.count)})')
      ..write('\n${s.hisnAlMuslim} — ${widget.session.category.displayTitle(s.isAr)}');
    if (z.reference.isNotEmpty) b.write('\n${z.reference}');
    b.write('\n\n— ${s.appName}');
    return b.toString();
  }

  @override
  Widget build(BuildContext context) {
    final scale = context.select<SettingsController, double>((st) => st.fontScale);
    final s = S.of(context);
    final total = _items.length;
    final done = _doneCount;
    final note = widget.session.note(s);

    return KeepAwake(
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.session.title(s)),
          actions: [
            IconButton(
              tooltip: s.resetCounters,
              icon: const Icon(Icons.restart_alt_rounded),
              onPressed: _confirmReset,
            ),
            const FontSizeButton(),
            const ThemeToggleButton(),
          ],
        ),
        body: ReadableWidth(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Column(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: total == 0 ? 0 : done / total,
                        minHeight: 7,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      s.doneOf(done, total),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ScrollablePositionedList.builder(
                  itemScrollController: _scroll,
                  initialScrollIndex: widget.initialIndex == null
                      ? 0
                      : (widget.initialIndex! + _offset).clamp(0, total + _offset - 1).toInt(),
                  itemCount: total + _offset,
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
                  itemBuilder: (context, index) {
                    if (note != null && index == 0) return _NoteBanner(note);
                    final i = index - _offset;
                    final z = _items[i];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: _ZikrCard(
                        zikr: z,
                        index: i,
                        total: total,
                        remaining: _remaining[i],
                        fontScale: scale,
                        onTap: () => _tap(i),
                        favorite: context.watch<AzkarRepository>().isFavItem(widget.session.category, i),
                        onFavorite: () async {
                          final repo = context.read<AzkarRepository>();
                          await repo.toggleFavItem(widget.session.category, i);
                          if (!mounted) return;
                          showSnack(this.context,
                              repo.isFavItem(widget.session.category, i) ? s.addedToFavorites : s.removedFromFavorites);
                        },
                        onCopy: () async {
                          await ShareService.copy(_shareText(z, s));
                          if (mounted) showSnack(this.context, s.zikrCopied);
                        },
                        onShareImage: () => openShareImage(
                          this.context,
                          text: z.text,
                          textFont: AppFonts.reading,
                          header: widget.session.title(s),
                          footer: '${s.hisnAlMuslim} • ${s.sayTimes(z.count)}',
                          caption: _shareText(z, s),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NoteBanner extends StatelessWidget {
  const _NoteBanner(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.gold.withAlpha(30),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.gold.withAlpha(90)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline_rounded, color: AppColors.gold, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 13.5, height: 1.6))),
        ],
      ),
    );
  }
}

class _ZikrCard extends StatelessWidget {
  const _ZikrCard({
    required this.zikr,
    required this.index,
    required this.total,
    required this.remaining,
    required this.fontScale,
    required this.onTap,
    required this.onCopy,
    required this.onShareImage,
    required this.favorite,
    required this.onFavorite,
  });

  final bool favorite;
  final VoidCallback onFavorite;
  final Zikr zikr;
  final int index;
  final int total;
  final int remaining;
  final double fontScale;
  final VoidCallback onTap;
  final VoidCallback onCopy;
  final VoidCallback onShareImage;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final s = S.of(context);
    final done = remaining == 0;
    final doneTint = theme.colorScheme.primary.withAlpha(theme.brightness == Brightness.dark ? 40 : 22);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      decoration: BoxDecoration(
        color: done ? Color.alphaBlend(doneTint, theme.colorScheme.surface) : theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: done ? theme.colorScheme.primary.withAlpha(120) : theme.colorScheme.onSurface.withAlpha(18),
        ),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: done ? null : onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 8, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.gold.withAlpha(35),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        s.zikrOf(index + 1, total),
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        s.sayTimes(zikr.count),
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12, color: theme.colorScheme.primary),
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      tooltip: s.copy,
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.copy_rounded, size: 19),
                      onPressed: onCopy,
                    ),
                    IconButton(
                      tooltip: s.shareAsImage,
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.image_outlined, size: 20),
                      onPressed: onShareImage,
                    ),
                    IconButton(
                      tooltip: favorite ? s.removeFromFavorites : s.addToFavorites,
                      visualDensity: VisualDensity.compact,
                      icon: Icon(
                        favorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                        size: 20,
                        color: favorite ? Colors.red.shade400 : null,
                      ),
                      onPressed: onFavorite,
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8, top: 4),
                  child: Text(
                    zikr.text,
                    textAlign: TextAlign.justify,
                    textDirection: TextDirection.rtl,
                    style: TextStyle(
                      fontFamily: AppFonts.reading,
                      fontSize: 21 * fontScale,
                      height: 1.95,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                ),
                if (!s.isAr && zikr.textEn.isNotEmpty)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8, top: 8),
                    child: Text(
                      zikr.textEn,
                      textDirection: TextDirection.ltr,
                      style: TextStyle(
                        fontSize: 15 * fontScale,
                        height: 1.6,
                        color: theme.colorScheme.onSurface.withAlpha(200),
                      ),
                    ),
                  ),
                if (zikr.virtue.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Container(
                    margin: const EdgeInsetsDirectional.only(end: 8),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary.withAlpha(18),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      zikr.virtue,
                      style: TextStyle(
                        fontSize: 14 * fontScale,
                        height: 1.7,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ),
                ],
                if (zikr.reference.isNotEmpty)
                  // التخريج والفضل (من حاشية حصن المسلم) بلون مميز
                  Container(
                    margin: const EdgeInsetsDirectional.only(end: 8, top: 10),
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
                    decoration: BoxDecoration(
                      color: AppColors.gold.withAlpha(theme.brightness == Brightness.dark ? 30 : 26),
                      borderRadius: BorderRadius.circular(12),
                      border: BorderDirectional(
                        start: BorderSide(color: AppColors.gold.withAlpha(200), width: 3),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.takhrijTitle,
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.gold),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          zikr.reference,
                          textDirection: TextDirection.rtl,
                          style: TextStyle(
                            fontSize: 13.5 * fontScale,
                            height: 1.7,
                            color: theme.brightness == Brightness.dark ? AppColors.goldSoft : const Color(0xFF7A5A12),
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 10),
                Center(
                  child: _CounterButton(
                    remaining: remaining,
                    total: zikr.count,
                    onTap: done ? null : onTap,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// زر العداد: يعرض المتبقي / الكلي، مع حلقة تقدّم يتغير لونها عند الاكتمال.
class _CounterButton extends StatelessWidget {
  const _CounterButton({required this.remaining, required this.total, required this.onTap});

  final int remaining;
  final int total;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final s = S.of(context);
    final done = remaining == 0;
    final progress = total == 0 ? 1.0 : (total - remaining) / total;
    final color = done ? theme.colorScheme.primary : AppColors.gold;

    return SizedBox(
      width: 92,
      height: 92,
      child: Material(
        shape: const CircleBorder(),
        color: color.withAlpha(28),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned.fill(
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(end: progress),
                    duration: const Duration(milliseconds: 250),
                    builder: (_, v, __) => CircularProgressIndicator(
                      value: v,
                      strokeWidth: 6,
                      color: color,
                      backgroundColor: theme.colorScheme.onSurface.withAlpha(20),
                    ),
                  ),
                ),
              ),
              if (done)
                Icon(Icons.check_rounded, size: 40, color: color)
              else
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: FittedBox(
                    child: Text(
                      '${s.n(remaining)} / ${s.n(total)}',
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: theme.colorScheme.onSurface),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
