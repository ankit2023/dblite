import 'dart:io';
import 'dart:math';
import 'package:dblite/core/widgets/custom_explorer/create_folder_dialog.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart' as path_provider;
import 'package:permission_handler/permission_handler.dart';
import 'package:dblite/core/utils/my_toast.dart';
import 'package:google_fonts/google_fonts.dart';

part 'file_item.dart';
part 'custom_explorer_bottom_bar.dart';
part 'custom_explorer_body.dart';

Future<String?> showCustomExplorer({
  required BuildContext context,
  bool onlyFolder = false,
  String? initialPath,
  List<String>? allowedExtensions,
}) async {
  return showDialog<String>(
    context: context,
    useSafeArea: false,
    useRootNavigator: true,
    builder: (context) {
      return _CustomExplorer(
        onlyFolder: onlyFolder,
        initialPath: initialPath,
        allowedExtensions: allowedExtensions,
      );
    },
  );
}

class _CustomExplorer extends StatefulWidget {
  const _CustomExplorer({
    this.onlyFolder = false,
    this.initialPath,
    this.allowedExtensions,
  });

  final bool onlyFolder;
  final String? initialPath;
  final List<String>? allowedExtensions;

  @override
  State<_CustomExplorer> createState() => _CustomExplorerState();
}

class _CustomExplorerState extends State<_CustomExplorer> {
  @override
  Widget build(BuildContext context) {
    final isRoot = currentPath == rootPath;

    final filteredItems = _currentItems.where((item) {
      if (searchQuery.isEmpty) return true;
      return item.name.toLowerCase().contains(searchQuery.toLowerCase());
    }).toList();

    return PopScope(
      canPop: isRoot || !hasPermission || errorMessage != null,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        _navigateUp();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.onlyFolder ? "Select Folder" : "Select File"),
          leading: IconButton(
            icon: Icon(Icons.arrow_back),
            onPressed: () {
              if (isRoot || !hasPermission || errorMessage != null) {
                context.pop();
              } else {
                _navigateUp();
              }
            },
          ),
          actions: [
            if (hasPermission && errorMessage == null)
              IconButton(
                icon: Icon(Icons.create_new_folder_rounded, size: 24.sp),
                tooltip: "Create Folder",
                onPressed: () async {
                  final folderName = await showCreateFolderDialog(context);
                  if (folderName != null && folderName.isNotEmpty) {
                    _createFolder(folderName);
                  }
                },
              ),
          ],
        ),
        body: Column(
          children: [
            if (hasPermission &&
                errorMessage == null &&
                currentPath != null) ...[
              Container(
                height: 48.h,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Theme.of(
                    context,
                  ).colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
                  border: Border(
                    bottom: BorderSide(
                      color: Theme.of(
                        context,
                      ).dividerColor.withValues(alpha: 0.5),
                    ),
                  ),
                ),
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: EdgeInsets.symmetric(horizontal: 16.w),
                  itemCount: _buildBreadcrumbs().length,
                  itemBuilder: (context, index) {
                    final crumbs = _buildBreadcrumbs();
                    final crumb = crumbs[index];
                    final isLast = index == crumbs.length - 1;

                    return Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        InkWell(
                          onTap: isLast
                              ? null
                              : () => _loadDirectory(crumb['path']!),
                          borderRadius: BorderRadius.circular(8.r),
                          child: Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: 8.w,
                              vertical: 6.h,
                            ),
                            child: Text(
                              crumb['name']!,
                              style: GoogleFonts.outfit(
                                fontSize: 13.sp,
                                fontWeight: isLast
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                                color: isLast
                                    ? Theme.of(context).colorScheme.primary
                                    : Theme.of(
                                        context,
                                      ).colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ),
                        if (!isLast)
                          Icon(
                            Icons.chevron_right_rounded,
                            size: 16.sp,
                            color: Theme.of(context).colorScheme.outline,
                          ),
                      ],
                    );
                  },
                ),
              ),
            ],

            Expanded(
              child: _CustomExplorerBody(
                filteredItems: filteredItems,
                isLoading: isLoading,
                hasPermission: hasPermission,
                rootPath: rootPath,
                currentPath: currentPath,
                selectedPath: selectedPath,
                onlyFolder: widget.onlyFolder,
                errorMessage: errorMessage,
                onGoToParentTap: _navigateUp,
                onRetryTap: _initializeExplorer,
                onSelectedPathChange: (path) {
                  setState(() {
                    selectedPath = path;
                  });
                },
                onLoadDirectory: _loadDirectory,
              ),
            ),

            if (hasPermission && errorMessage == null)
              _CustomExplorerBottomBar(
                isSelected: selectedPath != null,
                selectionName: selectedPath != null
                    ? p.basename(selectedPath!)
                    : null,
                onlyFolder: widget.onlyFolder,
                currentPath: currentPath,
                selectedPath: selectedPath,
              ),
          ],
        ),
      ),
    );
  }

  String? rootPath;
  String? currentPath;
  String? selectedPath;
  List<FileItem> _currentItems = [];
  bool isLoading = true;
  bool hasPermission = false;
  String? errorMessage;
  String searchQuery = '';

  @override
  void initState() {
    super.initState();
    _initializeExplorer();
  }

  Future<void> _initializeExplorer() async {
    final granted = await _checkAndRequestPermission();
    if (!mounted) return;

    if (!granted) {
      setState(() {
        hasPermission = false;
        isLoading = false;
      });
      return;
    }

    setState(() {
      hasPermission = true;
    });

    try {
      final detectedRoot = await _determineRootPath();
      rootPath = detectedRoot;

      String startPath = widget.initialPath ?? detectedRoot;
      if (!await Directory(startPath).exists()) {
        startPath = detectedRoot;
      }

      await _loadDirectory(startPath);
    } catch (e) {
      setState(() {
        errorMessage = "Error initializing explorer: $e";
        isLoading = false;
      });
    }
  }

  Future<bool> _checkAndRequestPermission() async {
    if (Platform.isAndroid) {
      final status = await Permission.manageExternalStorage.status;
      if (status.isGranted) return true;

      final requestStatus = await Permission.manageExternalStorage.request();
      if (requestStatus.isGranted) return true;

      final storageStatus = await Permission.storage.status;
      if (storageStatus.isGranted) return true;

      final requestStorageStatus = await Permission.storage.request();
      return requestStorageStatus.isGranted;
    }
    return true;
  }

  Future<String> _determineRootPath() async {
    if (Platform.isAndroid) {
      final rootDir = Directory('/storage/emulated/0');
      if (await rootDir.exists()) {
        return rootDir.path;
      }
      final extDir = await path_provider.getExternalStorageDirectory();
      if (extDir != null) {
        return extDir.path;
      }
    }
    final docsDir = await path_provider.getApplicationDocumentsDirectory();
    return docsDir.path;
  }

  Future<void> _loadDirectory(String path) async {
    setState(() {
      isLoading = true;
      errorMessage = null;
      selectedPath = widget.onlyFolder ? path : null;
    });

    try {
      final dir = Directory(path);
      final entities = await dir.list().toList();

      final items = await Future.wait(
        entities.map((entity) async {
          final name = p.basename(entity.path);
          if (name.startsWith('.')) return null;

          final isDir = entity is Directory;
          if (widget.onlyFolder && !isDir) return null;

          if (!isDir &&
              widget.allowedExtensions != null &&
              widget.allowedExtensions!.isNotEmpty) {
            final ext = p.extension(entity.path).toLowerCase();
            final matches = widget.allowedExtensions!.any((allowed) {
              final formattedAllowed = allowed.startsWith('.')
                  ? allowed.toLowerCase()
                  : '.$allowed'.toLowerCase();
              return ext == formattedAllowed;
            });
            if (!matches) return null;
          }

          try {
            final stat = await entity.stat();
            return FileItem(
              entity: entity,
              name: name,
              isDirectory: isDir,
              stat: stat,
            );
          } catch (_) {
            return FileItem(
              entity: entity,
              name: name,
              isDirectory: isDir,
              stat: null,
            );
          }
        }),
      );

      final validItems = items.whereType<FileItem>().toList();

      validItems.sort((a, b) {
        if (a.isDirectory && !b.isDirectory) return -1;
        if (!a.isDirectory && b.isDirectory) return 1;
        return a.name.toLowerCase().compareTo(b.name.toLowerCase());
      });

      if (!mounted) return;
      setState(() {
        currentPath = path;
        _currentItems = validItems;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        currentPath = path;
        isLoading = false;
        errorMessage = "Could not open folder: $e";
      });
    }
  }

  void _navigateUp() {
    if (currentPath == null || rootPath == null) return;
    if (currentPath == rootPath) return;

    final parentPath = Directory(currentPath!).parent.path;
    _loadDirectory(parentPath);
  }

  Future<void> _createFolder(String name) async {
    if (currentPath == null) return;
    final newFolderPath = p.join(currentPath!, name);

    try {
      final newDir = Directory(newFolderPath);
      if (await newDir.exists()) {
        MyToast.warning("Folder already exists");
        return;
      }
      await newDir.create();
      MyToast.success("Folder '$name' created successfully");
      _loadDirectory(currentPath!);
    } catch (e) {
      MyToast.error("Failed to create folder: $e");
    }
  }

  List<Map<String, String>> _buildBreadcrumbs() {
    final breadcrumbs = <Map<String, String>>[];
    if (rootPath == null || currentPath == null) return breadcrumbs;

    breadcrumbs.add({'name': 'Root', 'path': rootPath!});

    if (currentPath == rootPath) {
      return breadcrumbs;
    }

    if (currentPath!.startsWith(rootPath!)) {
      final relative = currentPath!.substring(rootPath!.length);
      final parts = relative.split('/').where((p) => p.isNotEmpty).toList();

      String accPath = rootPath!;
      for (final part in parts) {
        accPath = p.join(accPath, part);
        breadcrumbs.add({'name': part, 'path': accPath});
      }
    } else {
      final parts = currentPath!.split('/').where((p) => p.isNotEmpty).toList();
      String accPath = '';
      for (final part in parts) {
        accPath = '$accPath/$part';
        breadcrumbs.add({'name': part, 'path': accPath});
      }
    }

    return breadcrumbs;
  }
}
