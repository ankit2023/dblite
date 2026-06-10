part of 'custom_explorer.dart';

class FileItem extends Equatable {
  final FileSystemEntity entity;
  final String name;
  final bool isDirectory;
  final FileStat? stat;

  const FileItem({
    required this.entity,
    required this.name,
    required this.isDirectory,
    this.stat,
  });

  @override
  List<Object?> get props => [entity, name, isDirectory, stat];
}
