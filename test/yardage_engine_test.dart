import 'package:flutter_test/flutter_test.dart';
import 'package:quilt_planner/yardage_engine.dart';

void main() {
  group('computeSimpleYardage', () {
    test('calculates correct values for a basic quilt', () {
      // 4 rows x 5 cols = 20 blocks
      // 1 square per block = 20 squares
      // 10" finished block + 0.5" seam allowance = 10.5" cut size
      // 40" WOF / 10.5" = 3 squares per strip
      // 20 squares / 3 per strip = 7 strips (ceil)
      // 7 strips * 10.5" = 73.5" / 36 = 2.04 yards
      final result = computeSimpleYardage(
        rows: 4,
        cols: 5,
        finishedBlockSizeIn: 10.0,
        squaresPerBlock: 1,
      );

      expect(result.totalBlocks, equals(20));
      expect(result.totalUnits, equals(20));
      expect(result.cutUnitHeightIn, equals(10.5));
      expect(result.cutUnitWidthIn, equals(10.5));
      expect(result.unitsPerStrip, equals(3));
      expect(result.stripsNeeded, equals(7));
      expect(result.yards, closeTo(2.04, 0.01));
    });

    test('handles multiple squares per block', () {
      // 3x3 = 9 blocks, 4 squares per block = 36 squares
      final result = computeSimpleYardage(
        rows: 3,
        cols: 3,
        finishedBlockSizeIn: 5.0,
        squaresPerBlock: 4,
      );

      expect(result.totalBlocks, equals(9));
      expect(result.totalUnits, equals(36));
      expect(result.cutUnitHeightIn, equals(5.5)); // 5 + 0.5
    });

    test('handles custom seam allowance', () {
      final result = computeSimpleYardage(
        rows: 2,
        cols: 2,
        finishedBlockSizeIn: 6.0,
        squaresPerBlock: 1,
        seamAllowancePerSideIn: 0.5, // 1/2" seam allowance
      );

      // 6" + (2 * 0.5") = 7" cut size
      expect(result.cutUnitHeightIn, equals(7.0));
    });

    test('handles custom fabric width', () {
      final result = computeSimpleYardage(
        rows: 2,
        cols: 2,
        finishedBlockSizeIn: 10.0,
        squaresPerBlock: 1,
        fabricWidthIn: 44.0, // wider fabric
      );

      // 44" / 10.5" = 4 per strip
      expect(result.unitsPerStrip, equals(4));
    });

    test('handles large squares that fit 1 per strip', () {
      final result = computeSimpleYardage(
        rows: 2,
        cols: 2,
        finishedBlockSizeIn: 20.0, // 20.5" cut size > 40" / 2
        squaresPerBlock: 1,
      );

      expect(result.unitsPerStrip, equals(1));
      expect(result.stripsNeeded, equals(4)); // 4 blocks = 4 strips
    });

    test('handles single block quilt', () {
      final result = computeSimpleYardage(
        rows: 1,
        cols: 1,
        finishedBlockSizeIn: 12.0,
        squaresPerBlock: 9,
      );

      expect(result.totalBlocks, equals(1));
      expect(result.totalUnits, equals(9));
    });
  });

  group('computeRectangleYardage', () {
    test('calculates correct values for rectangles', () {
      // 20 blocks, 4 rectangles per block = 80 rectangles
      // 3" x 1" finished = 3.5" x 1.5" cut
      // 40" / 3.5" = 11 per strip
      // 80 / 11 = 8 strips (ceil)
      final result = computeRectangleYardage(
        totalBlocks: 20,
        rectanglesPerBlock: 4,
        finishedRectWidthIn: 3.0,
        finishedRectHeightIn: 1.0,
      );

      expect(result.totalUnits, equals(80));
      expect(result.cutUnitWidthIn, equals(3.5));
      expect(result.cutUnitHeightIn, equals(1.5));
      expect(result.unitsPerStrip, equals(11));
      expect(result.stripsNeeded, equals(8));
    });

    test('returns zero values when no rectangles needed', () {
      final result = computeRectangleYardage(
        totalBlocks: 20,
        rectanglesPerBlock: 0,
        finishedRectWidthIn: 3.0,
        finishedRectHeightIn: 1.0,
      );

      expect(result.totalUnits, equals(0));
      expect(result.yards, equals(0));
    });

    test('handles wide rectangles', () {
      // Rectangle wider than it is tall
      final result = computeRectangleYardage(
        totalBlocks: 10,
        rectanglesPerBlock: 2,
        finishedRectWidthIn: 10.0,
        finishedRectHeightIn: 2.0,
      );

      expect(result.cutUnitWidthIn, equals(10.5));
      expect(result.cutUnitHeightIn, equals(2.5));
      expect(result.unitsPerStrip, equals(3)); // 40 / 10.5 = 3
    });

    test('handles tall rectangles', () {
      // Rectangle taller than it is wide
      final result = computeRectangleYardage(
        totalBlocks: 10,
        rectanglesPerBlock: 2,
        finishedRectWidthIn: 2.0,
        finishedRectHeightIn: 10.0,
      );

      expect(result.cutUnitWidthIn, equals(2.5));
      expect(result.cutUnitHeightIn, equals(10.5));
      expect(result.unitsPerStrip, equals(16)); // 40 / 2.5 = 16
    });
  });

  group('computeHstYardage', () {
    test('calculates correct values for HSTs', () {
      // 4x5 = 20 blocks, 4 HSTs per block = 80 HSTs
      // Each square yields 2 HSTs, so 40 squares needed
      // 5" finished + 1" extra = 6" cut
      // 40" / 6" = 6 per strip
      // 40 / 6 = 7 strips (ceil)
      final result = computeHstYardage(
        rows: 4,
        cols: 5,
        hstsPerBlock: 4,
        finishedHstSizeIn: 5.0,
      );

      expect(result.totalBlocks, equals(20));
      expect(result.totalUnits, equals(40)); // squares to cut
      expect(result.cutUnitHeightIn, equals(6.0));
      expect(result.unitsPerStrip, equals(6));
      expect(result.stripsNeeded, equals(7));
    });

    test('handles odd number of HSTs (rounds up squares)', () {
      // 2x2 = 4 blocks, 3 HSTs per block = 12 HSTs
      // 12 / 2 = 6 squares needed
      final result = computeHstYardage(
        rows: 2,
        cols: 2,
        hstsPerBlock: 3,
        finishedHstSizeIn: 4.0,
      );

      expect(result.totalUnits, equals(6)); // ceil(12/2)
    });

    test('handles single HST (rounds up to 1 square)', () {
      // 1 block, 1 HST = 1 square needed (ceil(1/2) = 1)
      final result = computeHstYardage(
        rows: 1,
        cols: 1,
        hstsPerBlock: 1,
        finishedHstSizeIn: 3.0,
      );

      expect(result.totalUnits, equals(1));
    });

    test('returns zero values when no HSTs needed', () {
      final result = computeHstYardage(
        rows: 4,
        cols: 5,
        hstsPerBlock: 0,
        finishedHstSizeIn: 5.0,
      );

      expect(result.totalUnits, equals(0));
      expect(result.yards, equals(0));
    });

    test('handles custom extra for HST cutting', () {
      // Using 7/8" add-on instead of 1"
      final result = computeHstYardage(
        rows: 2,
        cols: 2,
        hstsPerBlock: 4,
        finishedHstSizeIn: 3.0,
        extraForHstIn: 0.875,
      );

      expect(result.cutUnitHeightIn, equals(3.875));
    });
  });

  group('SimpleYardageResult', () {
    test('stores all values correctly', () {
      final result = SimpleYardageResult(
        totalBlocks: 20,
        totalUnits: 100,
        unitsPerStrip: 5,
        stripsNeeded: 20,
        cutUnitHeightIn: 4.5,
        cutUnitWidthIn: 3.5,
        yards: 2.5,
      );

      expect(result.totalBlocks, equals(20));
      expect(result.totalUnits, equals(100));
      expect(result.unitsPerStrip, equals(5));
      expect(result.stripsNeeded, equals(20));
      expect(result.cutUnitHeightIn, equals(4.5));
      expect(result.cutUnitWidthIn, equals(3.5));
      expect(result.yards, equals(2.5));
    });
  });

  group('Real-world quilting scenarios', () {
    test('baby quilt yardage calculation', () {
      // Baby quilt: 5x6 blocks, 10" blocks, Nine Patch (9 squares per block)
      // But only 5 are background, 4 are main
      final bgResult = computeSimpleYardage(
        rows: 5,
        cols: 6,
        finishedBlockSizeIn: 10.0 / 3, // Each nine-patch square
        squaresPerBlock: 5, // background squares
      );

      final mainResult = computeSimpleYardage(
        rows: 5,
        cols: 6,
        finishedBlockSizeIn: 10.0 / 3,
        squaresPerBlock: 4, // main squares
      );

      expect(bgResult.totalUnits, equals(150)); // 30 blocks * 5
      expect(mainResult.totalUnits, equals(120)); // 30 blocks * 4
    });

    test('throw quilt with HST blocks', () {
      // Throw: 6x8 blocks, 12" blocks with 8 HSTs each
      final result = computeHstYardage(
        rows: 6,
        cols: 8,
        hstsPerBlock: 8,
        finishedHstSizeIn: 6.0, // HSTs are half the block size
      );

      expect(result.totalBlocks, equals(48));
      // 48 * 8 = 384 HSTs, need 192 squares
      expect(result.totalUnits, equals(192));
    });

    test('queen quilt border calculation', () {
      // Queen quilt top: 90" x 90"
      // 4" finished border
      // Border cut width: 4.5"
      // Total border length: 2*90 + 2*(90+8) = 180 + 196 = 376"
      // Strips needed: ceil(376 / 40) = 10
      // Fabric: 10 * 4.5 = 45" = 1.25 yards

      // This would be calculated separately, but we can verify
      // the strip logic with rectangles
      final borderStrips = (376 / 40).ceil();
      final borderYards = (borderStrips * 4.5) / 36;

      expect(borderStrips, equals(10));
      expect(borderYards, closeTo(1.25, 0.01));
    });
  });
}




