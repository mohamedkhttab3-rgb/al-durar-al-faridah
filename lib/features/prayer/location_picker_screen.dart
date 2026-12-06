import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/strings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/arabic_text.dart';
import '../../core/widgets/common_widgets.dart';
import 'city_db.dart';
import 'prayer_controller.dart';

/// اختيار الموقع: GPS، أو دولة ثم مدينة، أو إدخال الإحداثيات يدوياً.
class LocationPickerScreen extends StatefulWidget {
  const LocationPickerScreen({super.key});

  @override
  State<LocationPickerScreen> createState() => _LocationPickerScreenState();
}

class _LocationPickerScreenState extends State<LocationPickerScreen> {
  CityDb? _db;
  final _search = TextEditingController();
  bool _locating = false;

  @override
  void initState() {
    super.initState();
    CityDb.load().then((db) {
      if (mounted) setState(() => _db = db);
    });
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  String _gpsMessage(S s, LocateResult r) => switch (r) {
        LocateResult.serviceOff => s.gpsServiceOff,
        LocateResult.denied => s.gpsDenied,
        LocateResult.deniedForever => s.gpsDeniedForever,
        _ => s.gpsFailed,
      };

  Future<void> _useGps() async {
    final s = S.of(context);
    final controller = context.read<PrayerController>();
    setState(() => _locating = true);
    final result = await controller.useGps(s);
    if (!mounted) return;
    setState(() => _locating = false);
    if (result == LocateResult.ok) {
      showSnack(context, s.locationSaved);
      Navigator.of(context).pop();
    } else {
      showSnack(context, _gpsMessage(s, result));
    }
  }

  Future<void> _enterCoordinates() async {
    final s = S.of(context);
    final controller = context.read<PrayerController>();
    final lat = TextEditingController();
    final lng = TextEditingController();
    final name = TextEditingController();
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(s.enterCoordinates),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: lat,
                keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
                textDirection: TextDirection.ltr,
                decoration: InputDecoration(labelText: s.latitude, hintText: '30.0444'),
              ),
              TextField(
                controller: lng,
                keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
                textDirection: TextDirection.ltr,
                decoration: InputDecoration(labelText: s.longitude, hintText: '31.2357'),
              ),
              TextField(controller: name, decoration: InputDecoration(labelText: s.locationName)),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialog, false), child: Text(s.cancel)),
          FilledButton(onPressed: () => Navigator.pop(dialog, true), child: Text(s.save)),
        ],
      ),
    );
    if (saved != true || !mounted) return;
    final la = double.tryParse(ArabicText.latinDigits(lat.text.trim().replaceAll(',', '.')));
    final lo = double.tryParse(ArabicText.latinDigits(lng.text.trim().replaceAll(',', '.')));
    if (la == null || lo == null || la.abs() > 90 || lo.abs() > 180) {
      showSnack(context, s.invalidCoordinates);
      return;
    }
    final label = name.text.trim().isEmpty
        ? '${la.toStringAsFixed(2)}°, ${lo.toStringAsFixed(2)}°'
        : name.text.trim();
    String? country;
    final near = _db?.nearest(la, lo);
    if (near != null && near.$2 <= 600) country = near.$1.countryCode;
    await controller.setLocation(lat: la, lng: lo, place: label, countryCode: country);
    if (!mounted) return;
    showSnack(context, s.locationSaved);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final db = _db;
    final q = ArabicText.normalize(_search.text.trim());
    final qLatin = ArabicText.latinKey(_search.text.trim());
    final countries = db == null
        ? const <Country>[]
        : db.countries.where((c) {
            if (q.isEmpty) return true;
            // ملاحظة: البحث بالعربية يجعل المفتاح اللاتيني فارغاً — لا يُطابَق به حينئذ
            return ArabicText.normalize(c.nameAr).contains(q) ||
                (qLatin.isNotEmpty && ArabicText.latinKey(c.nameEn).contains(qLatin));
          }).toList();
    // البحث عن مدينة مباشرة من هنا أيضاً (مثل «الخرج» أو «Riyadh»)
    final cityHits = db == null || _search.text.trim().length < 2 ? const <City>[] : db.search(_search.text);
    if (db != null && s.isAr) {
      countries.sort((a, b) => a.nameAr.compareTo(b.nameAr));
    }

    return Scaffold(
      appBar: AppBar(title: Text(s.location)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: Column(
              children: [
                FilledButton.icon(
                  onPressed: _locating ? null : _useGps,
                  icon: _locating
                      ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.my_location_rounded),
                  label: Text(s.useMyLocation),
                  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: _enterCoordinates,
                  icon: const Icon(Icons.pin_drop_outlined),
                  label: Text(s.enterCoordinates),
                  style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(44)),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _search,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search),
                    hintText: s.searchCountryOrCity,
                    isDense: true,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: db == null
                ? const LoadingView()
                : countries.isEmpty && cityHits.isEmpty
                    ? Center(child: Text(s.noResults))
                    : ListView.builder(
                        itemCount: countries.length + cityHits.length,
                        itemBuilder: (context, i) {
                          if (i >= countries.length) {
                            final city = cityHits[i - countries.length];
                            return _CityTile(city: city, country: db.country(city.countryCode), popTwice: false);
                          }
                          final c = countries[i];
                          return ListTile(
                            leading: const Icon(Icons.public_rounded, color: AppColors.gold),
                            title: Text(c.label(s.isAr)),
                            subtitle: Text(s.citiesCount(c.cities.length)),
                            trailing: const Icon(Icons.chevron_right_rounded),
                            onTap: () async {
                              final done = await Navigator.of(context).push<bool>(
                                MaterialPageRoute(builder: (_) => _CityListScreen(country: c, db: db)),
                              );
                              if (done == true && context.mounted) Navigator.of(context).pop();
                            },
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}

class _CityListScreen extends StatefulWidget {
  const _CityListScreen({required this.country, required this.db});

  final Country country;
  final CityDb db;

  @override
  State<_CityListScreen> createState() => _CityListScreenState();
}

class _CityListScreenState extends State<_CityListScreen> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final raw = _search.text.trim();
    final cities = raw.isEmpty
        ? widget.country.cities
        : widget.db.search(raw, countryCode: widget.country.code, limit: 200);

    return Scaffold(
      appBar: AppBar(title: Text(widget.country.label(s.isAr))),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              controller: _search,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: s.searchCity,
                isDense: true,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
          ),
          Expanded(
            child: cities.isEmpty
                ? Center(child: Text(s.noResults))
                : ListView.builder(
                    itemCount: cities.length,
                    itemBuilder: (context, i) {
                      return _CityTile(city: cities[i], country: null, popTwice: true);
                    },
                  ),
          ),
        ],
      ),
    );
  }
}


/// مدينة في القائمة: الضغط يحفظها فوراً ويرجع لشاشة المواقيت.
class _CityTile extends StatelessWidget {
  const _CityTile({required this.city, required this.country, required this.popTwice});

  final City city;
  final Country? country;

  /// من شاشة مدن الدولة: نرجع شاشتين (المدن ثم الدول).
  final bool popTwice;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final main = city.label(s.isAr);
    final other = s.isAr ? city.name : city.nameAr;
    final parts = [
      if (country != null) country!.label(s.isAr),
      if (other.isNotEmpty && other != main) other,
    ];
    return ListTile(
      leading: const Icon(Icons.location_city_rounded, color: AppColors.gold),
      title: Text(main),
      subtitle: parts.isEmpty ? null : Text(parts.join(' • ')),
      onTap: () async {
        await context.read<PrayerController>().setLocation(
              lat: city.lat,
              lng: city.lng,
              place: main,
              countryCode: city.countryCode,
            );
        if (!context.mounted) return;
        showSnack(context, s.locationSavedPlace(main));
        Navigator.of(context).pop(true);
      },
    );
  }
}
