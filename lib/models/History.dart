// ignore: file_names
import 'package:hive/hive.dart';
part 'History.g.dart';

@HiveType(typeId: 1)
class History {
  @HiveField(0)
  final String cover;
  @HiveField(1)
  final String author;
  @HiveField(2)
  final String title;
  @HiveField(3)
  final String filePath;
  @HiveField(4)
  final String mediaType;
  @HiveField(5)
  final String audioPath;
  @HiveField(6)
  final String audioUrl;
  @HiveField(7)
  final List<String> imageUrls;
  @HiveField(8)
  final List<String> filePaths;
  @HiveField(9)
  final String sourceUrl;
  @HiveField(10)
  final bool isFavorite;

  History({
    required this.cover,
    required this.author,
    required this.title,
    required this.filePath,
    this.mediaType = 'video',
    this.audioPath = '',
    this.audioUrl = '',
    this.imageUrls = const [],
    this.filePaths = const [],
    this.sourceUrl = '',
    this.isFavorite = false,
  });
}
