import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/error_view.dart';
import '../../../shared/widgets/ui_kit.dart';
import '../../map/data/volcano_coordinates.dart';
import '../../volcano/data/models/volcano_model.dart';
import '../../volcano/providers/volcano_providers.dart';
import '../data/terrain_mesh_builder.dart';
import '../domain/hazard_models.dart';
import '../domain/terrain_models.dart';
import '../providers/hazard_providers.dart';
import '../providers/terrain_providers.dart';
import '../widgets/krb_layer_2d.dart';
import '../widgets/terrain_3d_canvas.dart';

/// Peta 3D topografi vulkanik + zona KRB untuk satu gunung api.
class Volcano3DScreen extends ConsumerStatefulWidget {
  final String volcanoId;

  const Volcano3DScreen({super.key, required this.volcanoId});

  @override
  ConsumerState<Volcano3DScreen> createState() => _Volcano3DScreenState();
}

class _Volcano3DScreenState extends ConsumerState<Volcano3DScreen> {
  TerrainCamera _camera = const TerrainCamera();

  KrbDrape _drape = const KrbDrape([]);
  TerrainGrid? _drapeGrid;
  HazardZoneCollection? _drapeCollection;

  KrbDrape _drapeFor(TerrainGrid? grid, HazardZoneCollection? collection) {
    if (grid == null) return const KrbDrape([]);
    if (identical(grid, _drapeGrid) && identical(collection, _drapeCollection)) {
      return _drape;
    }
    _drapeGrid = grid;
    _drapeCollection = collection;
    _drape = KrbDrape.build(grid, collection);
    return _drape;
  }

  VolcanoSummary? _findVolcano(VolcanoListResponse response) {
    for (final volcano in response.volcanoes) {
      if (volcano.id == widget.volcanoId) return volcano;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final listAsync = ref.watch(volcanoListProvider);
    final prefs = ref.watch(terrainPreferencesProvider);

    return Scaffold(
      backgroundColor: p.bg,
      body: SafeArea(
        bottom: false,
        child: listAsync.when(
          loading: () => _shell(
            const LoadingView(message: 'Menyiapkan peta 3D...'),
          ),
          error: (err, _) => _shell(
            ErrorView(
              title: 'Gagal Memuat Data Gunung',
              message: err.toString().replaceFirst('Exception: ', ''),
              onRetry: () => ref.read(volcanoListProvider.notifier).refresh(),
            ),
          ),
          data: (response) {
            final volcano = _findVolcano(response);
            if (volcano == null) {
              return _shell(
                ErrorView(
                  title: 'Gunung Tidak Ditemukan',
                  message: 'Data gunung "${widget.volcanoId}" tidak tersedia.',
                  onRetry: () => ref.read(volcanoListProvider.notifier).refresh(),
                ),
              );
            }
            return _buildBody(context, volcano, prefs);
          },
        ),
      ),
    );
  }

  Widget _shell(Widget child) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
          child: Row(
            children: [
              RoundIconButton(
                icon: Icons.arrow_back_rounded,
                onPressed: () => Navigator.of(context).maybePop(),
              ),
              const SizedBox(width: 12),
              Text('Peta 3D', style: Theme.of(context).textTheme.titleMedium),
            ],
          ),
        ),
        Expanded(child: child),
      ],
    );
  }

  Widget _buildBody(
    BuildContext context,
    VolcanoSummary volcano,
    TerrainPreferences prefs,
  ) {
    final p = context.palette;
    final isDesktop = MediaQuery.sizeOf(context).width >= 900;

    final coordinate = VolcanoCoordinatesData.getCoordinate(
      volcano.name,
      location: volcano.location,
    );

    final request = TerrainRequest(
      volcanoId: volcano.id,
      center: coordinate.latLng,
      extent: prefs.extent,
      quality: prefs.quality,
      isDark: p.isDark,
    );

    final geometryAsync = ref.watch(terrainGeometryProvider(request));
    final gridAsync = ref.watch(terrainGridProvider(request));
    final krbAsync = ref.watch(hazardZonesProvider(volcano.id));
    final krbCollection = krbAsync.asData?.value;
    final drape = _drapeFor(gridAsync.asData?.value, krbCollection);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(isDesktop ? 0 : 20, 12, isDesktop ? 0 : 20, 0),
          child: Row(
            children: [
              RoundIconButton(
                icon: Icons.arrow_back_rounded,
                onPressed: () => Navigator.of(context).maybePop(),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      volcano.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w500,
                        color: p.ink,
                      ),
                    ),
                    Row(
                      children: [
                        LevelMark(level: volcano.activityLevel, size: 22),
                        const SizedBox(width: 8),
                        Caption(
                          '${coordinate.elevation} m · ${prefs.extent.label} · '
                          'relief ×${prefs.exaggeration.toStringAsFixed(1)}',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              RoundIconButton(
                icon: Icons.center_focus_strong_rounded,
                tooltip: 'Reset sudut pandang',
                onPressed: () => setState(() => _camera = const TerrainCamera()),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: isDesktop ? 0 : 20),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(26),
              child: Container(
                color: p.card,
                child: geometryAsync.when(
                  loading: () => const LoadingView(
                    message: 'Mengunduh data elevasi & menyusun relief...',
                  ),
                  error: (err, _) => ErrorView(
                    title: 'Gagal Memuat Relief',
                    message: err.toString().replaceFirst('Exception: ', ''),
                    onRetry: () {
                      ref.invalidate(terrainGridProvider(request));
                      ref.invalidate(terrainGeometryProvider(request));
                    },
                  ),
                  data: (geometry) => Stack(
                    children: [
                      Positioned.fill(
                        child: Terrain3DCanvas(
                          geometry: geometry,
                          camera: _camera,
                          drape: drape,
                          isDark: p.isDark,
                          showKrb: prefs.showKrb,
                          onCameraChanged: (camera) =>
                              setState(() => _camera = camera),
                        ),
                      ),
                      Positioned(
                        left: 10,
                        top: 10,
                        child: _ElevationLegend(
                          minHeight: _minHeightOf(gridAsync.asData?.value),
                          maxHeight: _maxHeightOf(gridAsync.asData?.value),
                          isDark: p.isDark,
                        ),
                      ),
                      Positioned(
                        right: 10,
                        top: 10,
                        child: _CompassHint(darkMode: p.isDark),
                      ),
                      if (krbCollection != null && krbCollection.hasZones)
                        Positioned(
                          left: 10,
                          right: 10,
                          bottom: 10,
                          child: Align(
                            alignment: Alignment.bottomRight,
                            child: KrbLegend(
                              collection: krbCollection,
                              onTap: () => KrbZoneSheet.show(context, krbCollection),
                            ),
                          ),
                        ),
                      Positioned(
                        left: 10,
                        bottom: krbCollection != null && krbCollection.hasZones ? 66 : 10,
                        child: Caption(
                          'Elevasi: AWS Terrain Tiles · KRB: BIG Satu Peta/PVMBG',
                          color: p.isDark ? Colors.white70 : p.mut,
                          fontSize: 9.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        _ControlPanel(
          prefs: prefs,
          isDesktop: isDesktop,
          krbCollection: krbCollection,
          onPrefsChanged: (next) =>
              ref.read(terrainPreferencesProvider.notifier).update(next),
        ),
        if (!isDesktop) SizedBox(height: MediaQuery.paddingOf(context).bottom + 8),
      ],
    );
  }

  double? _minHeightOf(TerrainGrid? grid) => grid?.minHeight;
  double? _maxHeightOf(TerrainGrid? grid) => grid?.maxHeight;
}

class _ControlPanel extends StatelessWidget {
  final TerrainPreferences prefs;
  final bool isDesktop;
  final HazardZoneCollection? krbCollection;
  final ValueChanged<TerrainPreferences> onPrefsChanged;

  const _ControlPanel({
    required this.prefs,
    required this.isDesktop,
    required this.onPrefsChanged,
    this.krbCollection,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final zones = krbCollection;

    return Padding(
      padding: EdgeInsets.fromLTRB(isDesktop ? 0 : 20, 12, isDesktop ? 0 : 20, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final extent in TerrainExtent.values)
                PillChip(
                  label: extent.label,
                  selected: prefs.extent == extent,
                  onTap: () => onPrefsChanged(prefs.copyWith(extent: extent)),
                ),
              const SizedBox(width: 6),
              for (final quality in TerrainQuality.values)
                PillChip(
                  label: quality.label,
                  selected: prefs.quality == quality,
                  onTap: () => onPrefsChanged(prefs.copyWith(quality: quality)),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Icon(Icons.height_rounded, size: 18, color: p.mut),
              const SizedBox(width: 4),
              Caption('Perbesaran ketinggian ×${prefs.exaggeration.toStringAsFixed(1)}'),
              Expanded(
                child: Slider(
                  value: prefs.exaggeration,
                  min: TerrainCamera.minExaggeration,
                  max: TerrainCamera.maxExaggeration,
                  divisions: 25,
                  label: '×${prefs.exaggeration.toStringAsFixed(1)}',
                  onChanged: (value) =>
                      onPrefsChanged(prefs.copyWith(exaggeration: value)),
                ),
              ),
            ],
          ),
          Row(
            children: [
              Switch.adaptive(
                value: prefs.showKrb,
                onChanged: (value) => onPrefsChanged(prefs.copyWith(showKrb: value)),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  'Zona KRB di relief',
                  style: TextStyle(fontSize: 13, color: p.ink),
                ),
              ),
              if (zones != null && zones.hasZones)
                TextButton(
                  onPressed: () => KrbZoneSheet.show(context, zones),
                  child: const Text('INFO ZONA'),
                ),
            ],
          ),
          if (zones != null && !zones.hasZones)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.info_outline_rounded, size: 14, color: p.mut),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      zones.message ??
                          'Zona KRB resmi belum tersedia untuk gunung ini.',
                      style: TextStyle(fontSize: 11.5, height: 1.35, color: p.mut),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _ElevationLegend extends StatelessWidget {
  final double? minHeight;
  final double? maxHeight;
  final bool isDark;

  const _ElevationLegend({
    required this.isDark,
    this.minHeight,
    this.maxHeight,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: p.card.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: p.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          const Caption('Elevasi'),
          const SizedBox(height: 4),
          Row(
            children: [
              Container(
                width: 10,
                height: 54,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(4),
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: isDark
                        ? const [
                            Color(0xFF2C4A5E),
                            Color(0xFF44714F),
                            Color(0xFF7C8C46),
                            Color(0xFF8A7050),
                            Color(0xFF6E6660),
                            Color(0xFFB8B8BC),
                          ]
                        : const [
                            Color(0xFF3E6B4C),
                            Color(0xFF5E8C4A),
                            Color(0xFF8CA14E),
                            Color(0xFFB4A159),
                            Color(0xFF9C7B57),
                            Color(0xFFF0F1F3),
                          ],
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${(maxHeight ?? 0).round()} m',
                    style: TextStyle(fontSize: 10, color: p.ink),
                  ),
                  const SizedBox(height: 26),
                  Text(
                    '${(minHeight ?? 0).round()} m',
                    style: TextStyle(fontSize: 10, color: p.mut),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CompassHint extends StatelessWidget {
  final bool darkMode;

  const _CompassHint({required this.darkMode});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: p.card.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: p.line),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.navigation_rounded, size: 12, color: p.mut),
          const SizedBox(width: 4),
          Caption('Geser · cubit · gulir'),
        ],
      ),
    );
  }
}
