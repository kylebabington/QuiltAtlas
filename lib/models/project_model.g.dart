// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'project_model.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class QuiltSquareAdapter extends TypeAdapter<QuiltSquare> {
  @override
  final int typeId = 5;

  @override
  QuiltSquare read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return QuiltSquare(
      index: fields[0] as int,
      type: fields[1] as SquareLayoutType,
      rotationDegrees: fields[2] as int,
      fabricIndices: (fields[3] as List?)?.cast<int>(),
    );
  }

  @override
  void write(BinaryWriter writer, QuiltSquare obj) {
    writer
      ..writeByte(4)
      ..writeByte(0)
      ..write(obj.index)
      ..writeByte(1)
      ..write(obj.type)
      ..writeByte(2)
      ..write(obj.rotationDegrees)
      ..writeByte(3)
      ..write(obj.fabricIndices);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is QuiltSquareAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class BlockSquaresAdapter extends TypeAdapter<BlockSquares> {
  @override
  final int typeId = 6;

  @override
  BlockSquares read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return BlockSquares(
      row: fields[0] as int,
      col: fields[1] as int,
      squares: (fields[2] as List).cast<QuiltSquare>(),
    );
  }

  @override
  void write(BinaryWriter writer, BlockSquares obj) {
    writer
      ..writeByte(3)
      ..writeByte(0)
      ..write(obj.row)
      ..writeByte(1)
      ..write(obj.col)
      ..writeByte(2)
      ..write(obj.squares);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BlockSquaresAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class FabricModelAdapter extends TypeAdapter<FabricModel> {
  @override
  final int typeId = 1;

  @override
  FabricModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return FabricModel(
      name: fields[0] as String,
      colorValue: fields[1] as int,
    );
  }

  @override
  void write(BinaryWriter writer, FabricModel obj) {
    writer
      ..writeByte(2)
      ..writeByte(0)
      ..write(obj.name)
      ..writeByte(1)
      ..write(obj.colorValue);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FabricModelAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class UnitFabricAssignmentAdapter extends TypeAdapter<UnitFabricAssignment> {
  @override
  final int typeId = 2;

  @override
  UnitFabricAssignment read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return UnitFabricAssignment(
      unitKey: fields[0] as String,
      fabricIndex: fields[1] as int,
    );
  }

  @override
  void write(BinaryWriter writer, UnitFabricAssignment obj) {
    writer
      ..writeByte(2)
      ..writeByte(0)
      ..write(obj.unitKey)
      ..writeByte(1)
      ..write(obj.fabricIndex);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UnitFabricAssignmentAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class BlockSplitAdapter extends TypeAdapter<BlockSplit> {
  @override
  final int typeId = 3;

  @override
  BlockSplit read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return BlockSplit(
      row: fields[0] as int,
      col: fields[1] as int,
      unitKey: fields[2] as String,
      splitType: fields[3] as String,
      fabricIndices: (fields[4] as List?)?.cast<int>(),
      rotation: fields[5] as int,
    );
  }

  @override
  void write(BinaryWriter writer, BlockSplit obj) {
    writer
      ..writeByte(6)
      ..writeByte(0)
      ..write(obj.row)
      ..writeByte(1)
      ..write(obj.col)
      ..writeByte(2)
      ..write(obj.unitKey)
      ..writeByte(3)
      ..write(obj.splitType)
      ..writeByte(4)
      ..write(obj.fabricIndices)
      ..writeByte(5)
      ..write(obj.rotation);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BlockSplitAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class ProjectModelAdapter extends TypeAdapter<ProjectModel> {
  @override
  final int typeId = 0;

  @override
  ProjectModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return ProjectModel(
      name: fields[0] as String,
      blockId: fields[1] as String,
      blockSizeIn: fields[2] as double,
      rows: fields[3] as int,
      cols: fields[4] as int,
      borderWidthIn: fields[5] as double,
      bindingStripWidthIn: fields[6] as double,
      backingExtraIn: fields[7] as double,
      backgroundFabricName: fields[8] as String,
      mainFabricName: fields[9] as String,
      backgroundColorValue: fields[10] as int,
      mainColorValue: fields[11] as int,
      fabrics: (fields[12] as List?)?.cast<FabricModel>(),
      unitAssignments: (fields[13] as List?)?.cast<UnitFabricAssignment>(),
      borderFabricIndex: fields[14] as int?,
      bindingFabricIndex: fields[15] as int?,
      unitCustomizations: (fields[16] as List?)?.cast<BlockSplit>(),
    );
  }

  @override
  void write(BinaryWriter writer, ProjectModel obj) {
    writer
      ..writeByte(17)
      ..writeByte(0)
      ..write(obj.name)
      ..writeByte(1)
      ..write(obj.blockId)
      ..writeByte(2)
      ..write(obj.blockSizeIn)
      ..writeByte(3)
      ..write(obj.rows)
      ..writeByte(4)
      ..write(obj.cols)
      ..writeByte(5)
      ..write(obj.borderWidthIn)
      ..writeByte(6)
      ..write(obj.bindingStripWidthIn)
      ..writeByte(7)
      ..write(obj.backingExtraIn)
      ..writeByte(8)
      ..write(obj.backgroundFabricName)
      ..writeByte(9)
      ..write(obj.mainFabricName)
      ..writeByte(10)
      ..write(obj.backgroundColorValue)
      ..writeByte(11)
      ..write(obj.mainColorValue)
      ..writeByte(12)
      ..write(obj.fabrics)
      ..writeByte(13)
      ..write(obj.unitAssignments)
      ..writeByte(14)
      ..write(obj.borderFabricIndex)
      ..writeByte(15)
      ..write(obj.bindingFabricIndex)
      ..writeByte(16)
      ..write(obj.unitCustomizations);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ProjectModelAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class SquareLayoutTypeAdapter extends TypeAdapter<SquareLayoutType> {
  @override
  final int typeId = 4;

  @override
  SquareLayoutType read(BinaryReader reader) {
    switch (reader.readByte()) {
      case 0:
        return SquareLayoutType.solid;
      case 1:
        return SquareLayoutType.hst;
      case 2:
        return SquareLayoutType.qst;
      case 3:
        return SquareLayoutType.rectangle;
      default:
        return SquareLayoutType.solid;
    }
  }

  @override
  void write(BinaryWriter writer, SquareLayoutType obj) {
    switch (obj) {
      case SquareLayoutType.solid:
        writer.writeByte(0);
        break;
      case SquareLayoutType.hst:
        writer.writeByte(1);
        break;
      case SquareLayoutType.qst:
        writer.writeByte(2);
        break;
      case SquareLayoutType.rectangle:
        writer.writeByte(3);
        break;
    }
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SquareLayoutTypeAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
