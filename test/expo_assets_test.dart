import 'package:flutter_test/flutter_test.dart';
import 'package:siaga_gunung/features/expo/data/exhibit_assets.dart';
import 'package:siaga_gunung/features/expo/data/exhibit_config.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late ExpoBundle bundle;

  setUpAll(() async {
    bundle = await loadExpoBundle();
  });

  test('snapshot berisi 69 gunung dengan level valid', () {
    expect(bundle.snapshot.length, 69);
    final withLevel = bundle.snapshot.where((v) => v.level != null).length;
    expect(withLevel, 69);
    final total = bundle.countLevel('I') +
        bundle.countLevel('II') +
        bundle.countLevel('III') +
        bundle.countLevel('IV');
    expect(total, 69);
  });

  test('lima gunung panggung punya terrain 88x88 dan KRB', () {
    expect(bundle.stages.length, 5);
    expect(bundle.stageList.map((s) => s.volcano.id).toList(),
        ExhibitConfig.stageVolcanoIds);
    for (final stage in bundle.stageList) {
      expect(stage.grid.size, 88, reason: stage.volcano.id);
      expect(stage.grid.heights.length, 88 * 88);
      expect(stage.grid.maxHeight, greaterThan(500));
      expect(stage.grid.minHeight, greaterThan(-100));
      expect(stage.krb.hasZones, isTrue, reason: stage.volcano.id);
      expect(stage.grid.center.latitude, isNot(0));
      expect(stage.volcano.name, isNotEmpty);
    }
  });

  test('puncak gunung panggung masuk akal (Merapi > 2500 m)', () {
    final merapi = bundle.stages['merapi']!;
    expect(merapi.grid.maxHeight, greaterThan(2500));
    expect(merapi.grid.minHeight, lessThan(800));
  });

  test('ticker mengurutkan level tertinggi lebih dulu', () {
    final top = bundle.topLevels(limit: 3);
    expect(top.length, 3);
    final orders = top.map((v) => v.level!.sortOrder).toList();
    final sorted = [...orders]..sort();
    expect(orders, sorted);
  });

  test('bentuk terrain panggung: puncak membesar saat heat naik', () {
    final asset = bundle.stages['merapi']!;
    final cool = buildExpoTerrainShape(asset, isDark: true, heat: 0);
    final hot = buildExpoTerrainShape(asset, isDark: true, heat: 1);
    double maxZ(List<double> values) =>
        values.reduce((a, b) => a > b ? a : b);
    final coolMax = maxZ(cool.geometry.modelZ.toList());
    final hotMax = maxZ(hot.geometry.modelZ.toList());
    expect(hotMax, greaterThan(coolMax + 50));
    expect(hot.drape.isEmpty, cool.drape.isEmpty);
  });
}
