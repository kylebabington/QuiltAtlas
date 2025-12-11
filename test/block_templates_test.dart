import 'package:flutter_test/flutter_test.dart';
import 'package:quilt_planner/block_templates.dart';

void main() {
  group('BlockUnit', () {
    test('creates basic unit with required fields', () {
      final unit = BlockUnit(
        type: 'square',
        count: 4,
      );

      expect(unit.type, equals('square'));
      expect(unit.count, equals(4));
      expect(unit.fabricId, isNull);
    });

    test('creates unit with fabric assignment', () {
      final unit = BlockUnit(
        type: 'hst',
        count: 8,
        fabricId: 'background',
      );

      expect(unit.type, equals('hst'));
      expect(unit.count, equals(8));
      expect(unit.fabricId, equals('background'));
    });

    test('creates rectangle unit with size fractions', () {
      final unit = BlockUnit(
        type: 'rectangle',
        count: 4,
        fabricId: 'main',
        widthFractionOfBlock: 1.0,
        heightFractionOfBlock: 1.0 / 3.0,
      );

      expect(unit.widthFractionOfBlock, equals(1.0));
      expect(unit.heightFractionOfBlock, closeTo(0.333, 0.001));
    });
  });

  group('BlockTemplate', () {
    test('creates template with required fields', () {
      final template = BlockTemplate(
        id: 'test_block',
        name: 'Test Block',
        units: [
          BlockUnit(type: 'square', count: 4, fabricId: 'main'),
        ],
      );

      expect(template.id, equals('test_block'));
      expect(template.name, equals('Test Block'));
      expect(template.units.length, equals(1));
    });

    group('countUnitsOfType', () {
      test('counts all units of a type regardless of fabric', () {
        final template = BlockTemplate(
          id: 'test',
          name: 'Test',
          units: [
            BlockUnit(type: 'square', count: 4, fabricId: 'main'),
            BlockUnit(type: 'square', count: 5, fabricId: 'background'),
            BlockUnit(type: 'hst', count: 2, fabricId: 'main'),
          ],
        );

        expect(template.countUnitsOfType('square'), equals(9));
        expect(template.countUnitsOfType('hst'), equals(2));
        expect(template.countUnitsOfType('rectangle'), equals(0));
      });
    });

    group('countUnitsOfTypeForFabric', () {
      test('counts units by type and fabric', () {
        final template = BlockTemplate(
          id: 'test',
          name: 'Test',
          units: [
            BlockUnit(type: 'square', count: 4, fabricId: 'main'),
            BlockUnit(type: 'square', count: 5, fabricId: 'background'),
            BlockUnit(type: 'hst', count: 2, fabricId: 'main'),
          ],
        );

        expect(template.countUnitsOfTypeForFabric('square', 'main'), equals(4));
        expect(template.countUnitsOfTypeForFabric('square', 'background'), equals(5));
        expect(template.countUnitsOfTypeForFabric('hst', 'main'), equals(2));
        expect(template.countUnitsOfTypeForFabric('hst', 'background'), equals(0));
      });

      test('defaults null fabricId to main', () {
        final template = BlockTemplate(
          id: 'test',
          name: 'Test',
          units: [
            BlockUnit(type: 'square', count: 3), // null fabricId
          ],
        );

        expect(template.countUnitsOfTypeForFabric('square', 'main'), equals(3));
        expect(template.countUnitsOfTypeForFabric('square', 'background'), equals(0));
      });
    });

    group('firstUnitOfType', () {
      test('returns first unit of given type', () {
        final template = BlockTemplate(
          id: 'test',
          name: 'Test',
          units: [
            BlockUnit(type: 'square', count: 4),
            BlockUnit(type: 'rectangle', count: 2, widthFractionOfBlock: 0.5),
            BlockUnit(type: 'hst', count: 8),
          ],
        );

        final rectUnit = template.firstUnitOfType('rectangle');
        expect(rectUnit, isNotNull);
        expect(rectUnit!.count, equals(2));
        expect(rectUnit.widthFractionOfBlock, equals(0.5));
      });

      test('returns null for non-existent type', () {
        final template = BlockTemplate(
          id: 'test',
          name: 'Test',
          units: [
            BlockUnit(type: 'square', count: 4),
          ],
        );

        expect(template.firstUnitOfType('qst'), isNull);
      });
    });
  });

  group('blockTemplates list', () {
    test('contains expected number of templates', () {
      expect(blockTemplates.length, greaterThanOrEqualTo(3));
    });

    test('all templates have unique IDs', () {
      final ids = blockTemplates.map((t) => t.id).toSet();
      expect(ids.length, equals(blockTemplates.length));
    });

    test('all templates have non-empty names', () {
      for (final template in blockTemplates) {
        expect(template.name, isNotEmpty);
      }
    });

    test('all templates have at least one unit', () {
      for (final template in blockTemplates) {
        expect(template.units, isNotEmpty);
      }
    });
  });

  group('Nine Patch template', () {
    late BlockTemplate ninePatch;

    setUpAll(() {
      ninePatch = blockTemplates.firstWhere((t) => t.id == 'nine_patch');
    });

    test('exists in templates', () {
      expect(ninePatch, isNotNull);
    });

    test('has correct name', () {
      expect(ninePatch.name, equals('Nine Patch'));
    });

    test('has 9 total squares', () {
      expect(ninePatch.countUnitsOfType('square'), equals(9));
    });

    test('has 5 background squares', () {
      expect(ninePatch.countUnitsOfTypeForFabric('square', 'background'), equals(5));
    });

    test('has 4 main squares', () {
      expect(ninePatch.countUnitsOfTypeForFabric('square', 'main'), equals(4));
    });
  });

  group('Ohio Star template', () {
    late BlockTemplate ohioStar;

    setUpAll(() {
      ohioStar = blockTemplates.firstWhere((t) => t.id == 'ohio_star');
    });

    test('exists in templates', () {
      expect(ohioStar, isNotNull);
    });

    test('has correct name', () {
      expect(ohioStar.name, equals('Ohio Star'));
    });

    test('has 5 total squares (1 center + 4 corners)', () {
      expect(ohioStar.countUnitsOfType('square'), equals(5));
    });

    test('has 1 main center square', () {
      expect(ohioStar.countUnitsOfTypeForFabric('square', 'main'), equals(1));
    });

    test('has 4 background corner squares', () {
      expect(ohioStar.countUnitsOfTypeForFabric('square', 'background'), equals(4));
    });

    test('has QST units for star points', () {
      expect(ohioStar.countUnitsOfType('qst'), greaterThan(0));
    });
  });

  group('Churn Dash template', () {
    late BlockTemplate churnDash;

    setUpAll(() {
      churnDash = blockTemplates.firstWhere((t) => t.id == 'churn_dash');
    });

    test('exists in templates', () {
      expect(churnDash, isNotNull);
    });

    test('has correct name', () {
      expect(churnDash.name, equals('Churn Dash'));
    });

    test('has center square', () {
      expect(churnDash.countUnitsOfType('square'), greaterThan(0));
    });

    test('has HST units', () {
      expect(churnDash.countUnitsOfType('hst'), greaterThan(0));
    });

    test('has rectangle units for rails', () {
      expect(churnDash.countUnitsOfType('rectangle'), greaterThan(0));
    });

    test('rectangle has size fractions defined', () {
      final rectUnit = churnDash.firstUnitOfType('rectangle');
      expect(rectUnit, isNotNull);
      expect(rectUnit!.widthFractionOfBlock, isNotNull);
      expect(rectUnit.heightFractionOfBlock, isNotNull);
    });
  });

  group('Pinwheel template', () {
    test('exists in templates', () {
      final pinwheel = blockTemplates.where((t) => t.id == 'pinwheel');
      expect(pinwheel, isNotEmpty);
    });

    test('has HST units', () {
      final pinwheel = blockTemplates.firstWhere((t) => t.id == 'pinwheel');
      expect(pinwheel.countUnitsOfType('hst'), greaterThan(0));
    });
  });

  group('Flying Geese template', () {
    test('exists in templates', () {
      final flyingGeese = blockTemplates.where((t) => t.id == 'flying_geese');
      expect(flyingGeese, isNotEmpty);
    });
  });

  group('Log Cabin template', () {
    test('exists in templates', () {
      final logCabin = blockTemplates.where((t) => t.id == 'log_cabin');
      expect(logCabin, isNotEmpty);
    });

    test('has center square', () {
      final logCabin = blockTemplates.firstWhere((t) => t.id == 'log_cabin');
      expect(logCabin.countUnitsOfType('square'), greaterThan(0));
    });

    test('has rectangle strips', () {
      final logCabin = blockTemplates.firstWhere((t) => t.id == 'log_cabin');
      expect(logCabin.countUnitsOfType('rectangle'), greaterThan(0));
    });
  });
}




