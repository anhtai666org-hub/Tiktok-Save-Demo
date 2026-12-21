// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'History.dart';

class HistoryAdapter extends TypeAdapter<History> {
  @override
  final int typeId = 1;

  @override
  History read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return History(
      cover: fields[0] as String? ?? '',
      author: fields[1] as String? ?? '',
      title: fields[2] as String? ?? '',
      filePath: fields[3] as String? ?? '',
      mediaType: fields[4] as String? ?? 'video',
      audioPath: fields[5] as String? ?? '',
      audioUrl: fields[6] as String? ?? '',
      imageUrls: (fields[7] as List?)?.cast<String>() ?? const [],
      filePaths: (fields[8] as List?)?.cast<String>() ?? const [],
      sourceUrl: fields[9] as String? ?? '',
      isFavorite: fields[10] as bool? ?? false,
    );
  }

  @override
  void write(BinaryWriter writer, History obj) {
    writer
      ..writeByte(11)
      ..writeByte(0)..write(obj.cover)
      ..writeByte(1)..write(obj.author)
      ..writeByte(2)..write(obj.title)
      ..writeByte(3)..write(obj.filePath)
      ..writeByte(4)..write(obj.mediaType)
      ..writeByte(5)..write(obj.audioPath)
      ..writeByte(6)..write(obj.audioUrl)
      ..writeByte(7)..write(obj.imageUrls)
      ..writeByte(8)..write(obj.filePaths)
      ..writeByte(9)..write(obj.sourceUrl)
      ..writeByte(10)..write(obj.isFavorite);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HistoryAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
