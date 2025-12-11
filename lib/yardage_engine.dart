// =====================================
// yardage_engine.dart
// =====================================
//
// This file contains the "brain" for yardage calculations.
//
// Right now we have three helpers:
//
//   1) computeSimpleYardage (for SQUARE units)
//   2) computeRectangleYardage (for RECTANGLE units)
//   3) computeHstYardage (for HALF-SQUARE TRIANGLES)
//
// All of them return a SimpleYardageResult, which describes:
//   - how many units (or cut squares) we need
//   - how many per strip
//   - how many strips
//   - how many yards
// =====================================

/// A simple data holder class for results of yardage calculation.
///
/// We use this type for squares, rectangles, and HST squares.
///
/// NOTE:
///   For HSTs, `totalUnits` will mean:
///     "number of squares to cut to make HSTs",
///   not the number of HST units themselves.
///   We'll keep track of HST count separately at the call site.
class SimpleYardageResult {
  // Total number of blocks in the quilt (rows * cols).
  final int totalBlocks;

  // Total number of "units" that must be cut.
  //
  // For squares:    number of squares.
  // For rectangles: number of rectangles.
  // For HSTs:       number of SQUARES we must cut to make the HSTs.
  final int totalUnits;

  // How many units we can cut across a single WOF strip.
  final int unitsPerStrip;

  // How many WOF strips we need to cut.
  final int stripsNeeded;

  // The CUT unit height in inches (strip height).
  final double cutUnitHeightIn;

  // The CUT unit width in inches (across the WOF).
  final double cutUnitWidthIn;

  // Total yardage required, in yards.
  final double yards;

  SimpleYardageResult({
    required this.totalBlocks,
    required this.totalUnits,
    required this.unitsPerStrip,
    required this.stripsNeeded,
    required this.cutUnitHeightIn,
    required this.cutUnitWidthIn,
    required this.yards,
  });
}

/// Computes a VERY SIMPLE yardage estimate for SQUARE units.
///
/// Used for "main squares" in the block.
///
/// ASSUMPTIONS:
///   - Quilt is a rectangular grid of [rows] x [cols] blocks.
///   - Each block uses [squaresPerBlock] identical squares,
///     all of the same finished size.
///   - [finishedBlockSizeIn] is the finished SIZE of the square
///     (same height and width).
///   - Seam allowance is 1/4" on each side.
///   - Fabric width is [fabricWidthIn] inches (WOF).
SimpleYardageResult computeSimpleYardage({
  required int rows,
  required int cols,
  required double finishedBlockSizeIn,
  int squaresPerBlock = 1,
  double fabricWidthIn = 40.0,
  double seamAllowancePerSideIn = 0.25,
}) {
  // 1. Total blocks in the quilt.
  final int totalBlocks = rows * cols;

  // 2. Total squares needed for the whole quilt.
  final int totalSquares = totalBlocks * squaresPerBlock;

  // 3. CUT square size (add seam allowances on both sides).
  final double cutSquareSizeIn =
      finishedBlockSizeIn + 2 * seamAllowancePerSideIn;

  // 4. How many squares fit across ONE WOF strip?
  int squaresPerStrip = (fabricWidthIn / cutSquareSizeIn).floor();
  if (squaresPerStrip < 1) {
    squaresPerStrip = 1; // safety
  }

  // 5. How many strips do we need?
  final int stripsNeeded =
      (totalSquares / squaresPerStrip).ceil();

  // 6. Total fabric inches, then convert to yards.
  final double totalFabricInches =
      stripsNeeded * cutSquareSizeIn;
  final double yards = totalFabricInches / 36.0;

  // 7. Return a result object.
  return SimpleYardageResult(
    totalBlocks: totalBlocks,
    totalUnits: totalSquares,
    unitsPerStrip: squaresPerStrip,
    stripsNeeded: stripsNeeded,
    cutUnitHeightIn: cutSquareSizeIn,
    cutUnitWidthIn: cutSquareSizeIn,
    yards: yards,
  );
}

/// Computes a simple yardage estimate for RECTANGLE units.
///
/// Think of things like the "rails" in a Churn Dash block.
///
/// ASSUMPTIONS:
///   - We already know how many rectangles we need overall.
///   - Each rectangle has a finished WIDTH and HEIGHT.
///   - Seam allowance is 1/4" on each side.
///   - Fabric width is [fabricWidthIn] inches (WOF).
///
/// Cutting model:
///   * We cut strips whose HEIGHT is the rectangle's cut height.
///   * Across the WOF, we sub-cut pieces of the rectangle's cut width.
///
///   unitsPerStrip = floor(fabricWidthIn / cutRectWidthIn)
///   stripsNeeded   = ceil(totalRectangles / unitsPerStrip)
SimpleYardageResult computeRectangleYardage({
  required int totalBlocks,
  required int rectanglesPerBlock,
  required double finishedRectWidthIn,
  required double finishedRectHeightIn,
  double fabricWidthIn = 40.0,
  double seamAllowancePerSideIn = 0.25,
}) {
  // 1. Total rectangles needed.
  final int totalRectangles = totalBlocks * rectanglesPerBlock;

  if (totalRectangles == 0) {
    return SimpleYardageResult(
      totalBlocks: totalBlocks,
      totalUnits: 0,
      unitsPerStrip: 0,
      stripsNeeded: 0,
      cutUnitHeightIn: 0,
      cutUnitWidthIn: 0,
      yards: 0,
    );
  }

  // 2. CUT width/height with seam allowances.
  final double cutRectWidthIn =
      finishedRectWidthIn + 2 * seamAllowancePerSideIn;
  final double cutRectHeightIn =
      finishedRectHeightIn + 2 * seamAllowancePerSideIn;

  // 3. Rectangles per strip across WOF.
  int rectsPerStrip = (fabricWidthIn / cutRectWidthIn).floor();
  if (rectsPerStrip < 1) {
    rectsPerStrip = 1;
  }

  // 4. Strips needed.
  final int stripsNeeded =
      (totalRectangles / rectsPerStrip).ceil();

  // 5. Fabric inches + yards.
  final double totalFabricInches =
      stripsNeeded * cutRectHeightIn;
  final double yards = totalFabricInches / 36.0;

  return SimpleYardageResult(
    totalBlocks: totalBlocks,
    totalUnits: totalRectangles,
    unitsPerStrip: rectsPerStrip,
    stripsNeeded: stripsNeeded,
    cutUnitHeightIn: cutRectHeightIn,
    cutUnitWidthIn: cutRectWidthIn,
    yards: yards,
  );
}

/// Computes a simple yardage estimate for HALF-SQUARE TRIANGLES (HSTs).
///
/// Cutting method:
///   - We cut squares,
///   - Sew & cut along the diagonal,
///   - Each square yields 2 HST units.
///
/// ASSUMPTIONS:
///   - Quilt has [rows] x [cols] blocks.
///   - Each block uses [hstsPerBlock] HST units.
///   - [finishedHstSizeIn] is the finished SIZE (one side) of the HST.
///   - Cut square size = finishedHstSizeIn + [extraForHstIn]
///     (a common rule-of-thumb is finished + 1").
///   - Each square yields 2 HSTs.
///   - Strip height = cut square size.
///   - unitsPerStrip = how many squares fit across WOF.
///   - totalUnits in the result = number of squares to cut.
SimpleYardageResult computeHstYardage({
  required int rows,
  required int cols,
  required int hstsPerBlock,
  required double finishedHstSizeIn,
  double extraForHstIn = 1.0,      // add 1" over finished size
  double fabricWidthIn = 40.0,
}) {
  // 1. Total blocks & HSTs.
  final int totalBlocks = rows * cols;
  final int totalHsts = totalBlocks * hstsPerBlock;

  if (totalHsts == 0) {
    return SimpleYardageResult(
      totalBlocks: totalBlocks,
      totalUnits: 0,
      unitsPerStrip: 0,
      stripsNeeded: 0,
      cutUnitHeightIn: 0,
      cutUnitWidthIn: 0,
      yards: 0,
    );
  }

  // 2. Each cut square yields 2 HSTs.
  //    squaresNeeded = ceil(totalHsts / 2)
  final int squaresNeeded = (totalHsts / 2).ceil();

  // 3. Cut square size for HSTs:
  //      finished size + some extra (e.g. 1")
  final double cutSquareSizeIn = finishedHstSizeIn + extraForHstIn;

  // 4. Squares per strip across WOF.
  int squaresPerStrip = (fabricWidthIn / cutSquareSizeIn).floor();
  if (squaresPerStrip < 1) {
    squaresPerStrip = 1;
  }

  // 5. Strips needed.
  final int stripsNeeded =
      (squaresNeeded / squaresPerStrip).ceil();

  // 6. Total fabric length in inches and in yards.
  final double totalFabricInches =
      stripsNeeded * cutSquareSizeIn;
  final double yards = totalFabricInches / 36.0;

  // 7. Return result.
  //
  //    NOTE: totalUnits here is "squares to cut", not HST count.
  return SimpleYardageResult(
    totalBlocks: totalBlocks,
    totalUnits: squaresNeeded,
    unitsPerStrip: squaresPerStrip,
    stripsNeeded: stripsNeeded,
    cutUnitHeightIn: cutSquareSizeIn,
    cutUnitWidthIn: cutSquareSizeIn,
    yards: yards,
  );
}
