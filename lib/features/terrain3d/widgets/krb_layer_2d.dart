import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/ui_kit.dart';
import '../domain/hazard_models.dart';

/// Poligon KRB siap digambar di flutter_map.
///
/// Urutan gambar dari zona luar (KRB I) ke dalam (KRB III), sehingga zona
/// paling berbahaya tetap terlihat di atas.
List<Polygon> buildKrbPolygons(
  HazardZoneCollection collection, {
  required bool isDark,
}) {
  final polygons = <Polygon>[];

  final zones = [...collection.zones]
    ..sort((a, b) => a.level.level.compareTo(b.level.level));

  for (final zone in zones) {
    final color = zone.level.color(isDark: isDark);
    for (final zonePolygon in zone.polygons) {
      for (final ring in zonePolygon.rings) {
        polygons.add(
          Polygon(
            points: ring.outer,
            holePointsList: ring.holes.isEmpty ? null : ring.holes,
            color: color.withValues(alpha: isDark ? 0.26 : 0.22),
            borderColor: color.withValues(alpha: 0.95),
            borderStrokeWidth: 1.4,
          ),
        );
      }
    }
  }

  return polygons;
}

/// Legenda ringkas zona KRB + sumber & tahun terbit.
class KrbLegend extends StatelessWidget {
  final HazardZoneCollection collection;
  final VoidCallback? onTap;

  const KrbLegend({super.key, required this.collection, this.onTap});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final year = collection.yearLabel;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: p.card.withValues(alpha: 0.94),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: p.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Wrap(
              spacing: 12,
              runSpacing: 4,
              children: [
                for (final zone in collection.zones)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: zone.level.color(isDark: p.isDark),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        zone.level.label,
                        style: TextStyle(fontSize: 12, color: p.ink),
                      ),
                    ],
                  ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              year == null
                  ? 'Zona KRB resmi · BIG Satu Peta/PVMBG'
                  : 'Zona KRB terbit $year · BIG Satu Peta/PVMBG',
              style: TextStyle(fontSize: 10.5, color: p.mut),
            ),
          ],
        ),
      ),
    );
  }
}

/// Lembar informasi zona: daftar zona + deskripsi bahaya asli + tautan peta resmi.
class KrbZoneSheet extends StatelessWidget {
  final HazardZoneCollection collection;

  const KrbZoneSheet({super.key, required this.collection});

  static Future<void> show(BuildContext context, HazardZoneCollection collection) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => KrbZoneSheet(collection: collection),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final source = collection.source;
    final year = collection.yearLabel;

    return DraggableScrollableSheet(
      initialChildSize: 0.6,
      minChildSize: 0.35,
      maxChildSize: 0.92,
      expand: false,
      builder: (context, controller) => Container(
        decoration: BoxDecoration(
          color: p.bg,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: ListView(
          controller: controller,
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: p.line,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Zona KRB ${collection.volcanoName ?? ''}'.trim(),
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w500,
                color: p.ink,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              year == null
                  ? 'Peta Kawasan Rawan Bencana (PVMBG)'
                  : 'Peta Kawasan Rawan Bencana terbit $year',
              style: TextStyle(fontSize: 12.5, color: p.mut),
            ),
            const SizedBox(height: 18),
            for (final zone in collection.zones) ...[
              _ZoneBlock(zone: zone),
              const SizedBox(height: 14),
            ],
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: p.card,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: p.line),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Catatan penting',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: p.ink,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'KRB adalah peta kawasan rawan bencana yang bersifat umum, bukan '
                    'peringatan krisis. Kondisi letusan dapat melampaui batas zona ini. '
                    'Ikuti selalu arahan PVMBG/BNPB dan pemerintah setempat.',
                    style: TextStyle(fontSize: 12, height: 1.45, color: p.mut),
                  ),
                  if (source != null && source.name.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      'Sumber: ${source.name}',
                      style: TextStyle(fontSize: 11.5, color: p.mut),
                    ),
                  ],
                ],
              ),
            ),
            if (source != null && source.officialMapUrl.isNotEmpty) ...[
              const SizedBox(height: 14),
              SizedBox(
                height: 48,
                child: OutlinedButton.icon(
                  onPressed: () => launchUrl(
                    Uri.parse(source.officialMapUrl),
                    mode: LaunchMode.externalApplication,
                  ),
                  icon: const Icon(Icons.public_rounded, size: 18),
                  label: const Text('BUKA PETA KRB RESMI (MAGMA)'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ZoneBlock extends StatelessWidget {
  final KrbZone zone;

  const _ZoneBlock({required this.zone});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final color = zone.level.color(isDark: p.isDark);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: p.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                zone.level.label,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: p.ink,
                ),
              ),
              const Spacer(),
              if (zone.year != null)
                Caption('Terbit ${zone.year}')
              else
                const SizedBox.shrink(),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            zone.level.shortDescription,
            style: TextStyle(fontSize: 12.5, height: 1.45, color: p.ink),
          ),
          for (final hazard in zone.hazards) ...[
            const SizedBox(height: 6),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 5, right: 7),
                  child: Container(
                    width: 4,
                    height: 4,
                    decoration: BoxDecoration(color: p.mut, shape: BoxShape.circle),
                  ),
                ),
                Expanded(
                  child: Text(
                    hazard,
                    style: TextStyle(fontSize: 11.5, height: 1.4, color: p.mut),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Kontrol layer peta: zona KRB dan radius rekomendasi PVMBG.
class MapLayerSheet extends StatelessWidget {
  final bool krbVisible;
  final bool radiusVisible;
  final bool krbEnabled;
  final ValueChanged<bool> onKrbChanged;
  final ValueChanged<bool> onRadiusChanged;

  const MapLayerSheet({
    super.key,
    required this.krbVisible,
    required this.radiusVisible,
    required this.krbEnabled,
    required this.onKrbChanged,
    required this.onRadiusChanged,
  });

  static Future<void> show(
    BuildContext context, {
    required bool krbVisible,
    required bool radiusVisible,
    required bool krbEnabled,
    required ValueChanged<bool> onKrbChanged,
    required ValueChanged<bool> onRadiusChanged,
  }) {
    return showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => MapLayerSheet(
        krbVisible: krbVisible,
        radiusVisible: radiusVisible,
        krbEnabled: krbEnabled,
        onKrbChanged: onKrbChanged,
        onRadiusChanged: onRadiusChanged,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return Container(
      decoration: BoxDecoration(
        color: p.bg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 26),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Layer peta',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w500, color: p.ink),
          ),
          const SizedBox(height: 6),
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            value: krbVisible,
            onChanged: krbEnabled ? onKrbChanged : null,
            title: Text('Zona KRB resmi', style: TextStyle(color: p.ink)),
            subtitle: Text(
              krbEnabled
                  ? 'Peta Kawasan Rawan Bencana dari BIG Satu Peta/PVMBG'
                  : 'Pilih gunung dulu untuk menampilkan zonanya',
              style: TextStyle(fontSize: 12, color: p.mut),
            ),
          ),
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            value: radiusVisible,
            onChanged: onRadiusChanged,
            title: Text(
              'Radius rekomendasi PVMBG',
              style: TextStyle(color: p.ink),
            ),
            subtitle: Text(
              'Lingkaran estimasi berdasarkan level aktivitas saat ini — bukan batas KRB',
              style: TextStyle(fontSize: 12, color: p.mut),
            ),
          ),
        ],
      ),
    );
  }
}
