import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quilt_planner/models/project_model.dart';
import 'package:quilt_planner/block_templates.dart';

void main() {
  group('FabricModel', () {
    test('creates with required fields', () {
      final fabric = FabricModel(
        name: 'Kona Snow',
        colorValue: Colors.white.value,
      );

      expect(fabric.name, equals('Kona Snow'));
      expect(fabric.colorValue, equals(Colors.white.value));
    });

    test('color getter returns correct Color', () {
      final fabric = FabricModel(
        name: 'Navy',
        colorValue: const Color(0xFF0D47A1).value,
      );

      expect(fabric.color, equals(const Color(0xFF0D47A1)));
    });

    test('factory create works correctly', () {
      final fabric = FabricModel.create(
        name: 'Teal',
        color: Colors.teal,
      );

      expect(fabric.name, equals('Teal'));
      // Compare color values since MaterialColor != Color
      expect(fabric.color.value, equals(Colors.teal.value));
    });
  });

  group('UnitFabricAssignment', () {
    test('creates with required fields', () {
      final assignment = UnitFabricAssignment(
        unitKey: 'square_0',
        fabricIndex: 2,
      );

      expect(assignment.unitKey, equals('square_0'));
      expect(assignment.fabricIndex, equals(2));
    });

    test('supports different unit key formats', () {
      final assignments = [
        UnitFabricAssignment(unitKey: 'square_0', fabricIndex: 0),
        UnitFabricAssignment(unitKey: 'hst_5', fabricIndex: 1),
        UnitFabricAssignment(unitKey: 'rectangle_12', fabricIndex: 2),
        UnitFabricAssignment(unitKey: 'qst_3', fabricIndex: 0),
      ];

      expect(assignments.length, equals(4));
    });
  });

  group('ProjectModel', () {
    late BlockTemplate testBlock;

    setUpAll(() {
      testBlock = blockTemplates.firstWhere((t) => t.id == 'nine_patch');
    });

    test('creates with all required fields', () {
      final project = ProjectModel(
        name: 'Test Quilt',
        blockId: 'nine_patch',
        blockSizeIn: 12.0,
        rows: 4,
        cols: 5,
        borderWidthIn: 3.0,
        bindingStripWidthIn: 2.5,
        backingExtraIn: 4.0,
        backgroundFabricName: 'White',
        mainFabricName: 'Blue',
        backgroundColorValue: Colors.white.value,
        mainColorValue: Colors.blue.value,
      );

      expect(project.name, equals('Test Quilt'));
      expect(project.blockId, equals('nine_patch'));
      expect(project.blockSizeIn, equals(12.0));
      expect(project.rows, equals(4));
      expect(project.cols, equals(5));
    });

    test('block getter returns correct template', () {
      final project = ProjectModel(
        name: 'Test',
        blockId: 'ohio_star',
        blockSizeIn: 10.0,
        rows: 3,
        cols: 3,
        borderWidthIn: 2.0,
        bindingStripWidthIn: 2.5,
        backingExtraIn: 4.0,
        backgroundFabricName: 'BG',
        mainFabricName: 'Main',
        backgroundColorValue: Colors.grey.value,
        mainColorValue: Colors.red.value,
      );

      expect(project.block.id, equals('ohio_star'));
      expect(project.block.name, equals('Ohio Star'));
    });

    test('blockName getter returns template name', () {
      final project = ProjectModel(
        name: 'Test',
        blockId: 'churn_dash',
        blockSizeIn: 10.0,
        rows: 3,
        cols: 3,
        borderWidthIn: 2.0,
        bindingStripWidthIn: 2.5,
        backingExtraIn: 4.0,
        backgroundFabricName: 'BG',
        mainFabricName: 'Main',
        backgroundColorValue: Colors.grey.value,
        mainColorValue: Colors.red.value,
      );

      expect(project.blockName, equals('Churn Dash'));
    });

    test('legacy color getters work', () {
      final project = ProjectModel(
        name: 'Test',
        blockId: 'nine_patch',
        blockSizeIn: 10.0,
        rows: 3,
        cols: 3,
        borderWidthIn: 2.0,
        bindingStripWidthIn: 2.5,
        backingExtraIn: 4.0,
        backgroundFabricName: 'BG',
        mainFabricName: 'Main',
        backgroundColorValue: Colors.white.value,
        mainColorValue: Colors.teal.value,
      );

      expect(project.backgroundColor.value, equals(Colors.white.value));
      expect(project.mainColor.value, equals(Colors.teal.value));
    });

    group('fabricList', () {
      test('returns legacy fabrics when no custom fabrics set', () {
        final project = ProjectModel(
          name: 'Test',
          blockId: 'nine_patch',
          blockSizeIn: 10.0,
          rows: 3,
          cols: 3,
          borderWidthIn: 2.0,
          bindingStripWidthIn: 2.5,
          backingExtraIn: 4.0,
          backgroundFabricName: 'Background',
          mainFabricName: 'Main',
          backgroundColorValue: Colors.white.value,
          mainColorValue: Colors.blue.value,
        );

        final fabrics = project.fabricList;
        expect(fabrics.length, equals(2));
        expect(fabrics[0].name, equals('Background'));
        expect(fabrics[1].name, equals('Main'));
      });

      test('returns custom fabrics when set', () {
        final project = ProjectModel(
          name: 'Test',
          blockId: 'nine_patch',
          blockSizeIn: 10.0,
          rows: 3,
          cols: 3,
          borderWidthIn: 2.0,
          bindingStripWidthIn: 2.5,
          backingExtraIn: 4.0,
          backgroundFabricName: 'BG',
          mainFabricName: 'Main',
          backgroundColorValue: Colors.white.value,
          mainColorValue: Colors.blue.value,
          fabrics: [
            FabricModel(name: 'Fabric A', colorValue: Colors.red.value),
            FabricModel(name: 'Fabric B', colorValue: Colors.green.value),
            FabricModel(name: 'Fabric C', colorValue: Colors.blue.value),
          ],
        );

        final fabrics = project.fabricList;
        expect(fabrics.length, equals(3));
        expect(fabrics[0].name, equals('Fabric A'));
        expect(fabrics[1].name, equals('Fabric B'));
        expect(fabrics[2].name, equals('Fabric C'));
      });
    });

    group('getFabric', () {
      test('returns correct fabric by index', () {
        final project = ProjectModel(
          name: 'Test',
          blockId: 'nine_patch',
          blockSizeIn: 10.0,
          rows: 3,
          cols: 3,
          borderWidthIn: 2.0,
          bindingStripWidthIn: 2.5,
          backingExtraIn: 4.0,
          backgroundFabricName: 'BG',
          mainFabricName: 'Main',
          backgroundColorValue: Colors.white.value,
          mainColorValue: Colors.blue.value,
          fabrics: [
            FabricModel(name: 'First', colorValue: Colors.red.value),
            FabricModel(name: 'Second', colorValue: Colors.green.value),
          ],
        );

        expect(project.getFabric(0).name, equals('First'));
        expect(project.getFabric(1).name, equals('Second'));
      });

      test('returns first fabric for invalid index', () {
        final project = ProjectModel(
          name: 'Test',
          blockId: 'nine_patch',
          blockSizeIn: 10.0,
          rows: 3,
          cols: 3,
          borderWidthIn: 2.0,
          bindingStripWidthIn: 2.5,
          backingExtraIn: 4.0,
          backgroundFabricName: 'BG',
          mainFabricName: 'Main',
          backgroundColorValue: Colors.white.value,
          mainColorValue: Colors.blue.value,
          fabrics: [
            FabricModel(name: 'First', colorValue: Colors.red.value),
          ],
        );

        expect(project.getFabric(-1).name, equals('First'));
        expect(project.getFabric(99).name, equals('First'));
      });
    });

    group('getFabricIndexForUnit', () {
      test('returns assigned fabric index', () {
        final project = ProjectModel(
          name: 'Test',
          blockId: 'nine_patch',
          blockSizeIn: 10.0,
          rows: 3,
          cols: 3,
          borderWidthIn: 2.0,
          bindingStripWidthIn: 2.5,
          backingExtraIn: 4.0,
          backgroundFabricName: 'BG',
          mainFabricName: 'Main',
          backgroundColorValue: Colors.white.value,
          mainColorValue: Colors.blue.value,
          unitAssignments: [
            UnitFabricAssignment(unitKey: 'square_0', fabricIndex: 2),
            UnitFabricAssignment(unitKey: 'hst_3', fabricIndex: 1),
          ],
        );

        expect(project.getFabricIndexForUnit('square', 0, 0), equals(2));
        expect(project.getFabricIndexForUnit('hst', 3, 0), equals(1));
      });

      test('returns default when no assignment exists', () {
        final project = ProjectModel(
          name: 'Test',
          blockId: 'nine_patch',
          blockSizeIn: 10.0,
          rows: 3,
          cols: 3,
          borderWidthIn: 2.0,
          bindingStripWidthIn: 2.5,
          backingExtraIn: 4.0,
          backgroundFabricName: 'BG',
          mainFabricName: 'Main',
          backgroundColorValue: Colors.white.value,
          mainColorValue: Colors.blue.value,
          unitAssignments: [],
        );

        expect(project.getFabricIndexForUnit('square', 5, 1), equals(1));
      });

      test('returns default when unitAssignments is null', () {
        final project = ProjectModel(
          name: 'Test',
          blockId: 'nine_patch',
          blockSizeIn: 10.0,
          rows: 3,
          cols: 3,
          borderWidthIn: 2.0,
          bindingStripWidthIn: 2.5,
          backingExtraIn: 4.0,
          backgroundFabricName: 'BG',
          mainFabricName: 'Main',
          backgroundColorValue: Colors.white.value,
          mainColorValue: Colors.blue.value,
        );

        expect(project.getFabricIndexForUnit('square', 0, 0), equals(0));
      });
    });

    group('factory ProjectModel.create', () {
      test('creates project with multiple fabrics', () {
        final fabrics = [
          FabricModel.create(name: 'White', color: Colors.white),
          FabricModel.create(name: 'Blue', color: Colors.blue),
          FabricModel.create(name: 'Red', color: Colors.red),
        ];

        final project = ProjectModel.create(
          name: 'Multi-Fabric Quilt',
          block: testBlock,
          blockSizeIn: 10.0,
          rows: 4,
          cols: 5,
          borderWidthIn: 3.0,
          bindingStripWidthIn: 2.5,
          backingExtraIn: 4.0,
          fabrics: fabrics,
        );

        expect(project.name, equals('Multi-Fabric Quilt'));
        expect(project.fabricList.length, equals(3));
        expect(project.blockId, equals('nine_patch'));
      });

      test('sets legacy fields for backwards compatibility', () {
        final fabrics = [
          FabricModel.create(name: 'Background', color: Colors.grey),
          FabricModel.create(name: 'Main', color: Colors.teal),
        ];

        final project = ProjectModel.create(
          name: 'Test',
          block: testBlock,
          blockSizeIn: 10.0,
          rows: 3,
          cols: 3,
          borderWidthIn: 2.0,
          bindingStripWidthIn: 2.5,
          backingExtraIn: 4.0,
          fabrics: fabrics,
        );

        expect(project.backgroundFabricName, equals('Background'));
        expect(project.mainFabricName, equals('Main'));
        expect(project.backgroundColor.value, equals(Colors.grey.value));
        expect(project.mainColor.value, equals(Colors.teal.value));
      });

      test('handles single fabric (uses defaults)', () {
        final fabrics = [
          FabricModel.create(name: 'Only One', color: Colors.purple),
        ];

        final project = ProjectModel.create(
          name: 'Test',
          block: testBlock,
          blockSizeIn: 10.0,
          rows: 3,
          cols: 3,
          borderWidthIn: 2.0,
          bindingStripWidthIn: 2.5,
          backingExtraIn: 4.0,
          fabrics: fabrics,
        );

        expect(project.backgroundFabricName, equals('Only One'));
        // Main fabric should use default
        expect(project.mainFabricName, isNotEmpty);
      });

      test('stores unit assignments', () {
        final assignments = [
          UnitFabricAssignment(unitKey: 'square_0', fabricIndex: 0),
          UnitFabricAssignment(unitKey: 'square_1', fabricIndex: 1),
        ];

        final project = ProjectModel.create(
          name: 'Test',
          block: testBlock,
          blockSizeIn: 10.0,
          rows: 3,
          cols: 3,
          borderWidthIn: 2.0,
          bindingStripWidthIn: 2.5,
          backingExtraIn: 4.0,
          fabrics: [
            FabricModel.create(name: 'A', color: Colors.red),
            FabricModel.create(name: 'B', color: Colors.blue),
          ],
          unitAssignments: assignments,
        );

        expect(project.unitAssignments, isNotNull);
        expect(project.unitAssignments!.length, equals(2));
      });

      test('stores border and binding fabric indices', () {
        final project = ProjectModel.create(
          name: 'Test',
          block: testBlock,
          blockSizeIn: 10.0,
          rows: 3,
          cols: 3,
          borderWidthIn: 2.0,
          bindingStripWidthIn: 2.5,
          backingExtraIn: 4.0,
          fabrics: [
            FabricModel.create(name: 'A', color: Colors.red),
            FabricModel.create(name: 'B', color: Colors.blue),
            FabricModel.create(name: 'C', color: Colors.green),
          ],
          borderFabricIndex: 2,
          bindingFabricIndex: 1,
        );

        expect(project.borderFabricIndex, equals(2));
        expect(project.bindingFabricIndex, equals(1));
      });
    });

    group('factory ProjectModel.createLegacy', () {
      test('creates project with legacy 2-fabric system', () {
        final project = ProjectModel.createLegacy(
          name: 'Legacy Quilt',
          block: testBlock,
          blockSizeIn: 10.0,
          rows: 4,
          cols: 5,
          borderWidthIn: 3.0,
          bindingStripWidthIn: 2.5,
          backingExtraIn: 4.0,
          backgroundFabricName: 'Kona Snow',
          mainFabricName: 'Ruby Star',
          backgroundColor: Colors.white,
          mainColor: Colors.red,
        );

        expect(project.name, equals('Legacy Quilt'));
        expect(project.backgroundFabricName, equals('Kona Snow'));
        expect(project.mainFabricName, equals('Ruby Star'));
        expect(project.backgroundColor.value, equals(Colors.white.value));
        expect(project.mainColor.value, equals(Colors.red.value));
        expect(project.fabrics, isNull);
      });
    });

    test('handles unknown block ID gracefully', () {
      final project = ProjectModel(
        name: 'Test',
        blockId: 'nonexistent_block_id',
        blockSizeIn: 10.0,
        rows: 3,
        cols: 3,
        borderWidthIn: 2.0,
        bindingStripWidthIn: 2.5,
        backingExtraIn: 4.0,
        backgroundFabricName: 'BG',
        mainFabricName: 'Main',
        backgroundColorValue: Colors.white.value,
        mainColorValue: Colors.blue.value,
      );

      // Should return first template as fallback
      expect(project.block, isNotNull);
      expect(project.block.id, equals(blockTemplates.first.id));
    });
  });
}

