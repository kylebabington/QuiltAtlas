// =====================================
// block_templates.dart
// =====================================
//
// This file describes quilt BLOCK PATTERNS in a generic way.
//
// We are NOT doing yardage math here.
// We are only describing "recipes":
//    - which units make up a block
//    - how many of each unit
//    - (optionally) how big rectangles are vs. the block
//    - (optionally) which fabric they belong to
//
// Fabrics:
//   For now we use simple fabric roles:
//     - "background"
//     - "main"
//
// Later, you could map these to actual colors / fabric SKUs.
// =====================================

/// Represents one kind of unit inside a quilt block.
///
/// [type] examples:
///   - "square"
///   - "rectangle"
///   - "hst"  (half-square triangle)
///   - "qst"  (quarter-square triangle)
///
/// [count]:
///   - how many of this unit per block.
///
/// [fabricId] (optional):
///   - which fabric this unit uses (e.g. "background", "main").
///   - if null, we'll treat it as "main" by default.
///
/// For RECTANGLES we ALSO allow:
///   - [widthFractionOfBlock]
///   - [heightFractionOfBlock]
///
/// These say how large the rectangle is compared to the full block.
/// Example:
///   widthFractionOfBlock  = 1.0   (full block width)
///   heightFractionOfBlock = 1/3   (one third of the block height)
class BlockUnit {
  final String type;
  final int count;

  // Which fabric this unit uses ("background", "main", etc.)
  final String? fabricId;

  // Optional size info for rectangles as a fraction of the block size.
  final double? widthFractionOfBlock;
  final double? heightFractionOfBlock;

  BlockUnit({
    required this.type,
    required this.count,
    this.fabricId,
    this.widthFractionOfBlock,
    this.heightFractionOfBlock,
  });
}

/// Represents a quilt block pattern, like "Ohio Star" or "Nine Patch".
///
/// Each template has:
///  - a stable [id] (good for saving to a database or JSON later)
///  - a user-facing [name]
///  - a list of [BlockUnit]s describing its contents.
class BlockTemplate {
  final String id;
  final String name;
  final List<BlockUnit> units;

  const BlockTemplate({
    required this.id,
    required this.name,
    required this.units,
  });

  /// Count how many units of a given [type] this block has in total,
  /// regardless of fabric.
  int countUnitsOfType(String type) {
    int total = 0;
    for (final unit in units) {
      if (unit.type == type) {
        total += unit.count;
      }
    }
    return total;
  }

  /// Count how many units of a given [type] belong to a given [fabricId].
  ///
  /// Example:
  ///   squaresPerBlockForBackground =
  ///       template.countUnitsOfTypeForFabric('square', 'background');
  int countUnitsOfTypeForFabric(String type, String fabricId) {
    int total = 0;
    for (final unit in units) {
      // Default null fabric to "main" so old units behave reasonably.
      final unitFabric = unit.fabricId ?? 'main';
      if (unit.type == type && unitFabric == fabricId) {
        total += unit.count;
      }
    }
    return total;
  }

  /// Get the FIRST unit of a given [type], or null if none.
  ///
  /// Useful when we want size info for rectangles, etc.
  BlockUnit? firstUnitOfType(String type) {
    for (final unit in units) {
      if (unit.type == type) {
        return unit;
      }
    }
    return null;
  }
}

/// A small library of built-in block templates.
///
/// NOTE: These are simplified "recipes" meant for learning.
/// Real quilting patterns may need more detail.
final List<BlockTemplate> blockTemplates = [
  // ----------------------------
  //  Nine Patch
  // ----------------------------
  //
  // 3x3 grid of equal squares:
  //
  //  [■][■][■]
  //  [■][■][■]
  //  [■][■][■]
  //
  // We'll model a simple 2-fabric version:
  //   - 5 background squares
  //   - 4 main squares
  //
  BlockTemplate(
    id: 'nine_patch',
    name: 'Nine Patch',
    units: [
      BlockUnit(
        type: 'square',
        count: 5,
        fabricId: 'background',
      ),
      BlockUnit(
        type: 'square',
        count: 4,
        fabricId: 'main',
      ),
    ],
  ),

  // ----------------------------
  //  Ohio Star
  // ----------------------------
  //
  // Traditional 3x3 grid:
  //
  //  [corner bg][QST     ][corner bg]
  //  [QST      ][center  ][QST      ]
  //  [corner bg][QST     ][corner bg]
  //
  // Each QST cell has 4 triangles - 2 main (star points) + 2 background.
  // For cutting/yardage:
  //   - 1 center square (main)
  //   - 4 corner squares (background)
  //   - 4 QST units need main fabric (star points)
  //   - 4 QST units need background fabric (behind star points)
  //
  BlockTemplate(
    id: 'ohio_star',
    name: 'Ohio Star',
    units: [
      BlockUnit(
        type: 'square',
        count: 1,
        fabricId: 'main', // center
      ),
      BlockUnit(
        type: 'square',
        count: 4,
        fabricId: 'background', // corners
      ),
      BlockUnit(
        type: 'qst',
        count: 4,
        fabricId: 'main', // star point triangles
      ),
      BlockUnit(
        type: 'qst',
        count: 4,
        fabricId: 'background', // behind star points
      ),
    ],
  ),

  // ----------------------------
  //  Churn Dash
  // ----------------------------
  //
  // Traditional 3x3 grid:
  //
  //   [HST ][rail][HST ]
  //   [rail][ctr ][rail]
  //   [HST ][rail][HST ]
  //
  // - Center: 1 square (background)
  // - Corners: 4 HSTs (each half main, half background)
  // - Rails: 4 cells, each split into 2 rectangles (main + background)
  //
  // For cutting/yardage:
  //   - 1 center square (background)
  //   - 4 HSTs need main fabric
  //   - 4 HSTs need background fabric
  //   - 4 rail rectangles (main)
  //   - 4 rail rectangles (background)
  //
  BlockTemplate(
    id: 'churn_dash',
    name: 'Churn Dash',
    units: [
      BlockUnit(
        type: 'square',
        count: 1,
        fabricId: 'background', // center
      ),
      BlockUnit(
        type: 'hst',
        count: 4,
        fabricId: 'main', // corner triangles
      ),
      BlockUnit(
        type: 'hst',
        count: 4,
        fabricId: 'background', // corner triangles
      ),
      BlockUnit(
        type: 'rectangle',
        count: 4,
        fabricId: 'main', // rail halves
        widthFractionOfBlock: 1.0 / 3.0,
        heightFractionOfBlock: 1.0 / 6.0, // half of 1/3
      ),
      BlockUnit(
        type: 'rectangle',
        count: 4,
        fabricId: 'background', // rail halves
        widthFractionOfBlock: 1.0 / 3.0,
        heightFractionOfBlock: 1.0 / 6.0,
      ),
    ],
  ),

  // ----------------------------
  //  Pinwheel
  // ----------------------------
  //
  // 4 HST units arranged in a spinning pattern:
  //
  //   [◢][◣]
  //   [◤][◥]
  //
  // Each HST is half main, half background.
  // We model the main fabric triangles.
  //
  BlockTemplate(
    id: 'pinwheel',
    name: 'Pinwheel',
    units: [
      BlockUnit(
        type: 'hst',
        count: 4,
        fabricId: 'main',
      ),
      BlockUnit(
        type: 'hst',
        count: 4,
        fabricId: 'background',
      ),
    ],
  ),

  // ----------------------------
  //  Four Patch
  // ----------------------------
  //
  // Simple 2x2 grid:
  //
  //   [■][□]
  //   [□][■]
  //
  // 2 main squares, 2 background squares.
  //
  BlockTemplate(
    id: 'four_patch',
    name: 'Four Patch',
    units: [
      BlockUnit(
        type: 'square',
        count: 2,
        fabricId: 'main',
      ),
      BlockUnit(
        type: 'square',
        count: 2,
        fabricId: 'background',
      ),
    ],
  ),

  // ----------------------------
  //  Rail Fence
  // ----------------------------
  //
  // 3 vertical strips side by side:
  //
  //   [|][|][|]
  //
  // Alternating main and background.
  //
  BlockTemplate(
    id: 'rail_fence',
    name: 'Rail Fence',
    units: [
      BlockUnit(
        type: 'rectangle',
        count: 2,
        fabricId: 'main',
        widthFractionOfBlock: 1.0 / 3.0,
        heightFractionOfBlock: 1.0,
      ),
      BlockUnit(
        type: 'rectangle',
        count: 1,
        fabricId: 'background',
        widthFractionOfBlock: 1.0 / 3.0,
        heightFractionOfBlock: 1.0,
      ),
    ],
  ),

  // ----------------------------
  //  Log Cabin
  // ----------------------------
  //
  // Center square with strips (logs) around it.
  // Traditional pattern builds outward.
  //
  // Simplified model:
  //   - 1 center square (main - traditionally red)
  //   - 4 "light" strips (background)
  //   - 4 "dark" strips (main)
  //
  BlockTemplate(
    id: 'log_cabin',
    name: 'Log Cabin',
    units: [
      BlockUnit(
        type: 'square',
        count: 1,
        fabricId: 'main', // center
      ),
      BlockUnit(
        type: 'rectangle',
        count: 4,
        fabricId: 'background', // light logs
        widthFractionOfBlock: 0.2,
        heightFractionOfBlock: 0.6,
      ),
      BlockUnit(
        type: 'rectangle',
        count: 4,
        fabricId: 'main', // dark logs
        widthFractionOfBlock: 0.2,
        heightFractionOfBlock: 0.8,
      ),
    ],
  ),

  // ----------------------------
  //  Sawtooth Star
  // ----------------------------
  //
  // Similar to Ohio Star but uses HSTs instead of QSTs:
  //
  //   [corner][HST ][corner]
  //   [HST   ][ctr ][HST   ]
  //   [corner][HST ][corner]
  //
  // The HST units create the star points.
  //
  BlockTemplate(
    id: 'sawtooth_star',
    name: 'Sawtooth Star',
    units: [
      BlockUnit(
        type: 'square',
        count: 1,
        fabricId: 'main', // center
      ),
      BlockUnit(
        type: 'square',
        count: 4,
        fabricId: 'background', // corners
      ),
      BlockUnit(
        type: 'hst',
        count: 8, // 2 per side for star points
        fabricId: 'main',
      ),
    ],
  ),

  // ----------------------------
  //  Flying Geese (single unit)
  // ----------------------------
  //
  // One large triangle (goose) with two small
  // corner triangles (sky):
  //
  //      /\
  //     /  \
  //    /____\
  //
  // Modeled as rectangle with HST corners.
  // Traditional: 4 geese per block.
  //
  BlockTemplate(
    id: 'flying_geese',
    name: 'Flying Geese',
    units: [
      BlockUnit(
        type: 'rectangle',
        count: 4,
        fabricId: 'main', // geese
        widthFractionOfBlock: 1.0,
        heightFractionOfBlock: 0.25,
      ),
      BlockUnit(
        type: 'hst',
        count: 8, // 2 corners per goose × 4 geese
        fabricId: 'background',
      ),
    ],
  ),

  // ----------------------------
  //  Snowball
  // ----------------------------
  //
  // Large square with corners cut off (HSTs):
  //
  //   ◸────◹
  //   |    |
  //   ◺────◿
  //
  BlockTemplate(
    id: 'snowball',
    name: 'Snowball',
    units: [
      BlockUnit(
        type: 'square',
        count: 1,
        fabricId: 'main', // center
      ),
      BlockUnit(
        type: 'hst',
        count: 4, // corner triangles
        fabricId: 'background',
      ),
    ],
  ),

  // ----------------------------
  //  Hourglass
  // ----------------------------
  //
  // Two QSTs making an hourglass shape:
  //
  //     ◢◣
  //     ◥◤
  //
  BlockTemplate(
    id: 'hourglass',
    name: 'Hourglass',
    units: [
      BlockUnit(
        type: 'qst',
        count: 2,
        fabricId: 'main',
      ),
      BlockUnit(
        type: 'qst',
        count: 2,
        fabricId: 'background',
      ),
    ],
  ),
];
