import 'package:hive/hive.dart';
import 'package:flutter/material.dart';

import '../block_templates.dart';

part 'project_model.g.dart';

// ============================================================
// QuiltSquare - Represents a single square in a quilt block
// ============================================================

/// Layout types for a quilt square
@HiveType(typeId: 4)
enum SquareLayoutType {
  @HiveField(0)
  solid,
  @HiveField(1)
  hst,      // Half-Square Triangle
  @HiveField(2)
  qst,      // Quarter-Square Triangle
  @HiveField(3)
  rectangle // Horizontal strips
}

/// Represents a single square in a quilt block with its layout and rotation
@HiveType(typeId: 5)
class QuiltSquare {
  @HiveField(0)
  final int index; // 0–8 for a 9-patch, or whatever the block needs
  
  @HiveField(1)
  final SquareLayoutType type;
  
  @HiveField(2)
  final int rotationDegrees; // 0, 90, 180, 270
  
  @HiveField(3)
  final List<int> fabricIndices; // Fabric indices for each part
  
  QuiltSquare({
    required this.index,
    this.type = SquareLayoutType.solid,
    this.rotationDegrees = 0,
    List<int>? fabricIndices,
  }) : fabricIndices = fabricIndices ?? [0];
  
  QuiltSquare copyWith({
    SquareLayoutType? type,
    int? rotationDegrees,
    List<int>? fabricIndices,
  }) {
    return QuiltSquare(
      index: index,
      type: type ?? this.type,
      rotationDegrees: rotationDegrees ?? this.rotationDegrees,
      fabricIndices: fabricIndices ?? List.from(this.fabricIndices),
    );
  }
  
  /// Get the number of parts based on layout type
  int get partCount {
    switch (type) {
      case SquareLayoutType.solid:
        return 1;
      case SquareLayoutType.hst:
        return 2;
      case SquareLayoutType.qst:
        return 4;
      case SquareLayoutType.rectangle:
        return 3;
    }
  }
  
  /// Get fabric index for a specific part
  int getFabric(int partIndex, int defaultFabric) {
    if (partIndex >= fabricIndices.length) {
      return defaultFabric;
    }
    return fabricIndices[partIndex];
  }
  
  /// Create default fabrics list for a layout type
  static List<int> defaultFabricsForType(SquareLayoutType type) {
    switch (type) {
      case SquareLayoutType.solid:
        return [0];
      case SquareLayoutType.hst:
        return [0, 1];
      case SquareLayoutType.qst:
        return [0, 1, 0, 1];
      case SquareLayoutType.rectangle:
        return [0, 1, 0];
    }
  }
}

/// Stores all square customizations for a specific block position in the quilt
@HiveType(typeId: 6)
class BlockSquares {
  @HiveField(0)
  final int row;
  
  @HiveField(1)
  final int col;
  
  @HiveField(2)
  final List<QuiltSquare> squares;
  
  BlockSquares({
    required this.row,
    required this.col,
    required this.squares,
  });
  
  String get key => '${row}_$col';
  
  /// Get a square by index, or null if not customized
  QuiltSquare? getSquare(int index) {
    for (final sq in squares) {
      if (sq.index == index) return sq;
    }
    return null;
  }
  
  /// Create a copy with an updated square
  BlockSquares withUpdatedSquare(QuiltSquare square) {
    final newSquares = squares.where((s) => s.index != square.index).toList();
    newSquares.add(square);
    newSquares.sort((a, b) => a.index.compareTo(b.index));
    return BlockSquares(row: row, col: col, squares: newSquares);
  }
}

/// A single fabric with a name and color.
/// Stored as part of a project's fabric list.
@HiveType(typeId: 1)
class FabricModel {
  @HiveField(0)
  String name;

  @HiveField(1)
  int colorValue;

  FabricModel({
    required this.name,
    required this.colorValue,
  });

  Color get color => Color(colorValue);

  factory FabricModel.create({
    required String name,
    required Color color,
  }) {
    return FabricModel(name: name, colorValue: color.value);
  }
}

/// Assigns a fabric to a specific unit type within a block.
/// For example: "square_0" -> fabricIndex 2
@HiveType(typeId: 2)
class UnitFabricAssignment {
  @HiveField(0)
  String unitKey; // e.g., "square_0", "hst_1", "rectangle_0"

  @HiveField(1)
  int fabricIndex; // index into the project's fabrics list

  UnitFabricAssignment({
    required this.unitKey,
    required this.fabricIndex,
  });
}

/// Defines how a specific unit at a block position is split/displayed.
/// For example: square_0 at block (1,2) split into HST.
@HiveType(typeId: 3)
class BlockSplit {
  @HiveField(0)
  int row; // Block position row in quilt grid

  @HiveField(1)
  int col; // Block position column in quilt grid

  @HiveField(2)
  String unitKey; // Which unit in the block (e.g., "square_0")

  @HiveField(3)
  String splitType; // 'normal', 'hst', 'qst', 'rectangles'

  @HiveField(4)
  List<int>? fabricIndices; // Fabric indices for each part (2 for HST, 4 for QST, 3 for rectangles)

  @HiveField(5)
  int rotation; // Rotation: 0=default, 1=90°, 2=180°, 3=270° (or for HST: 0=tlbr, 1=trbl)

  BlockSplit({
    required this.row,
    required this.col,
    required this.unitKey,
    required this.splitType,
    this.fabricIndices,
    this.rotation = 0,
  });

  /// Get the number of parts based on split type
  int get partCount {
    switch (splitType) {
      case 'hst':
        return 2;
      case 'qst':
        return 4;
      case 'rectangles':
        return 3;
      default:
        return 0; // Normal uses the unit's assigned fabric
    }
  }

  /// Get fabric index for a specific part
  int getFabric(int partIndex, int defaultFabric) {
    if (fabricIndices == null || partIndex >= fabricIndices!.length) {
      return defaultFabric;
    }
    return fabricIndices![partIndex];
  }

  /// Unique key for this specific unit at this block position
  String get key => '${row}_${col}_$unitKey';
  
  /// Key for just the block position
  String get blockKey => '${row}_$col';
}

// Keep UnitCustomization as an alias for backwards compatibility
typedef UnitCustomization = BlockSplit;

/// Hive-compatible model for persisting quilt projects.
///
/// Now supports multiple fabrics and custom unit-to-fabric assignments.
@HiveType(typeId: 0)
class ProjectModel extends HiveObject {
  @HiveField(0)
  String name;

  @HiveField(1)
  String blockId;

  @HiveField(2)
  double blockSizeIn;

  @HiveField(3)
  int rows;

  @HiveField(4)
  int cols;

  @HiveField(5)
  double borderWidthIn;

  @HiveField(6)
  double bindingStripWidthIn;

  @HiveField(7)
  double backingExtraIn;

  // Legacy fields (kept for backwards compatibility)
  @HiveField(8)
  String backgroundFabricName;

  @HiveField(9)
  String mainFabricName;

  @HiveField(10)
  int backgroundColorValue;

  @HiveField(11)
  int mainColorValue;

  // New: List of fabrics for this project
  @HiveField(12)
  List<FabricModel>? fabrics;

  // New: Custom unit-to-fabric assignments
  // Key format: "unitType_index" e.g., "square_0", "hst_1"
  @HiveField(13)
  List<UnitFabricAssignment>? unitAssignments;

  // Which fabric index to use for borders (default: 0)
  @HiveField(14)
  int? borderFabricIndex;

  // Which fabric index to use for binding (default: 0)
  @HiveField(15)
  int? bindingFabricIndex;

  // Unit customizations (splits, conversions)
  @HiveField(16)
  List<UnitCustomization>? unitCustomizations;

  ProjectModel({
    required this.name,
    required this.blockId,
    required this.blockSizeIn,
    required this.rows,
    required this.cols,
    required this.borderWidthIn,
    required this.bindingStripWidthIn,
    required this.backingExtraIn,
    required this.backgroundFabricName,
    required this.mainFabricName,
    required this.backgroundColorValue,
    required this.mainColorValue,
    this.fabrics,
    this.unitAssignments,
    this.borderFabricIndex,
    this.bindingFabricIndex,
    this.unitCustomizations,
  });

  // -------------------------
  // Convenience getters
  // -------------------------

  /// Look up the BlockTemplate from the templates list.
  BlockTemplate get block {
    return blockTemplates.firstWhere(
      (t) => t.id == blockId,
      orElse: () => blockTemplates.first,
    );
  }

  String get blockName => block.name;

  /// Get the list of fabrics, with fallback to legacy 2-fabric system.
  List<FabricModel> get fabricList {
    if (fabrics != null && fabrics!.isNotEmpty) {
      return fabrics!;
    }
    // Fallback to legacy background/main fabrics
    return [
      FabricModel(name: backgroundFabricName, colorValue: backgroundColorValue),
      FabricModel(name: mainFabricName, colorValue: mainColorValue),
    ];
  }

  /// Get fabric at index, with bounds checking.
  FabricModel getFabric(int index) {
    final list = fabricList;
    if (index < 0 || index >= list.length) {
      return list.first;
    }
    return list[index];
  }

  /// Get the fabric index assigned to a specific unit.
  /// Returns the default fabric index if no custom assignment exists.
  int getFabricIndexForUnit(String unitType, int unitIndex, int defaultIndex) {
    if (unitAssignments == null) return defaultIndex;
    final key = '${unitType}_$unitIndex';
    for (final assignment in unitAssignments!) {
      if (assignment.unitKey == key) {
        return assignment.fabricIndex;
      }
    }
    return defaultIndex;
  }

  /// Get color for a specific unit.
  Color getColorForUnit(String unitType, int unitIndex, int defaultFabricIndex) {
    final fabricIndex = getFabricIndexForUnit(unitType, unitIndex, defaultFabricIndex);
    return getFabric(fabricIndex).color;
  }

  // Legacy getters for backwards compatibility
  Color get backgroundColor => Color(backgroundColorValue);
  Color get mainColor => Color(mainColorValue);

  // -------------------------
  // Factory constructors
  // -------------------------

  /// Get unit split for a specific unit at a specific block position, if any.
  BlockSplit? getUnitSplit(int row, int col, String unitKey) {
    if (unitCustomizations == null) return null;
    final key = '${row}_${col}_$unitKey';
    for (final c in unitCustomizations!) {
      if (c.key == key) return c;
    }
    return null;
  }
  
  /// Get all unit splits for a specific block position.
  List<BlockSplit> getSplitsForBlock(int row, int col) {
    if (unitCustomizations == null) return [];
    final blockKey = '${row}_$col';
    return unitCustomizations!.where((c) => c.blockKey == blockKey).toList();
  }

  /// Create a ProjectModel with multiple fabrics.
  factory ProjectModel.create({
    required String name,
    required BlockTemplate block,
    required double blockSizeIn,
    required int rows,
    required int cols,
    required double borderWidthIn,
    required double bindingStripWidthIn,
    required double backingExtraIn,
    required List<FabricModel> fabrics,
    List<UnitFabricAssignment>? unitAssignments,
    int borderFabricIndex = 0,
    int bindingFabricIndex = 0,
    List<UnitCustomization>? unitCustomizations,
  }) {
    // Keep legacy fields populated for backwards compatibility
    final bgFabric = fabrics.isNotEmpty ? fabrics[0] : FabricModel(name: 'Background', colorValue: Colors.grey.value);
    final mainFabric = fabrics.length > 1 ? fabrics[1] : FabricModel(name: 'Main', colorValue: Colors.teal.value);

    return ProjectModel(
      name: name,
      blockId: block.id,
      blockSizeIn: blockSizeIn,
      rows: rows,
      cols: cols,
      borderWidthIn: borderWidthIn,
      bindingStripWidthIn: bindingStripWidthIn,
      backingExtraIn: backingExtraIn,
      backgroundFabricName: bgFabric.name,
      mainFabricName: mainFabric.name,
      backgroundColorValue: bgFabric.colorValue,
      mainColorValue: mainFabric.colorValue,
      fabrics: fabrics,
      unitAssignments: unitAssignments,
      borderFabricIndex: borderFabricIndex,
      bindingFabricIndex: bindingFabricIndex,
      unitCustomizations: unitCustomizations,
    );
  }

  /// Legacy factory for backwards compatibility.
  factory ProjectModel.createLegacy({
    required String name,
    required BlockTemplate block,
    required double blockSizeIn,
    required int rows,
    required int cols,
    required double borderWidthIn,
    required double bindingStripWidthIn,
    required double backingExtraIn,
    required String backgroundFabricName,
    required String mainFabricName,
    required Color backgroundColor,
    required Color mainColor,
  }) {
    return ProjectModel(
      name: name,
      blockId: block.id,
      blockSizeIn: blockSizeIn,
      rows: rows,
      cols: cols,
      borderWidthIn: borderWidthIn,
      bindingStripWidthIn: bindingStripWidthIn,
      backingExtraIn: backingExtraIn,
      backgroundFabricName: backgroundFabricName,
      mainFabricName: mainFabricName,
      backgroundColorValue: backgroundColor.value,
      mainColorValue: mainColor.value,
    );
  }
}
