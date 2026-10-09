part of 'custom_explorer.dart';

class _CustomExplorerBody extends StatelessWidget {
  const _CustomExplorerBody({
    required this.isLoading,
    required this.filteredItems,
    required this.hasPermission,
    this.errorMessage,
    this.currentPath,
    this.selectedPath,
    this.rootPath,
    required this.onlyFolder,
    required this.onRetryTap,
    required this.onGoToParentTap,
    required this.onSelectedPathChange,
    required this.onLoadDirectory,
  });

  final bool isLoading;
  final List<FileItem> filteredItems;
  final bool hasPermission;
  final String? errorMessage;
  final String? currentPath;
  final String? selectedPath;
  final String? rootPath;
  final bool onlyFolder;

  final VoidCallback onRetryTap;
  final VoidCallback onGoToParentTap;
  final void Function(String? path) onSelectedPathChange;
  final void Function(String path) onLoadDirectory;

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (!hasPermission) {
      return Center(
        child: Padding(
          padding: EdgeInsets.all(24.r),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.folder_off_rounded,
                size: 64.sp,
                color: Theme.of(context).colorScheme.error,
              ),
              Gap(16.h),
              Text(
                "Storage Permission Required",
                style: GoogleFonts.outfit(fontSize: 18.sp, fontWeight: FontWeight.bold),
              ),
              Gap(8.h),
              Text(
                "This app requires storage permissions to navigate and select files/folders from your external storage.",
                textAlign: TextAlign.center,
                style: GoogleFonts.outfit(
                  fontSize: 13.sp,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              Gap(24.h),
              FilledButton.icon(
                icon: const Icon(Icons.security_rounded),
                label: const Text("Grant Permission"),
                onPressed: onRetryTap,
              ),
              Gap(12.h),
              OutlinedButton.icon(
                icon: const Icon(Icons.settings_rounded),
                label: const Text("Open App Settings"),
                onPressed: () => openAppSettings(),
              ),
            ],
          ),
        ),
      );
    }

    if (errorMessage != null) {
      return Center(
        child: Padding(
          padding: EdgeInsets.all(24.r),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.error_outline_rounded,
                size: 64.sp,
                color: Theme.of(context).colorScheme.error,
              ),
              Gap(16.h),
              Text(
                "Access Error",
                style: GoogleFonts.outfit(fontSize: 18.sp, fontWeight: FontWeight.bold),
              ),
              Gap(8.h),
              Text(
                errorMessage!,
                textAlign: TextAlign.center,
                style: GoogleFonts.outfit(
                  fontSize: 13.sp,
                  color: Theme.of(context).colorScheme.error,
                ),
              ),
              Gap(24.h),
              if (currentPath != rootPath)
                FilledButton.icon(
                  icon: const Icon(Icons.arrow_upward_rounded),
                  label: const Text("Go to Parent Folder"),
                  onPressed: onGoToParentTap,
                )
              else
                FilledButton.icon(
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text("Retry"),
                  onPressed: onRetryTap,
                ),
            ],
          ),
        ),
      );
    }
    if (filteredItems.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.folder_open_rounded,
              size: 64.sp,
              color: Theme.of(context).colorScheme.outline,
            ),
            Gap(16.h),
            Text(
              "This folder is empty",
              style: GoogleFonts.outfit(
                fontSize: 16.sp,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      itemCount: filteredItems.length,
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
      itemBuilder: (context, index) {
        final item = filteredItems[index];
        final isSelected = selectedPath == item.entity.path;

        return Card(
          margin: EdgeInsets.only(bottom: 8.h),
          elevation: isSelected ? 2 : 0,
          color: isSelected
              ? Theme.of(
                  context,
                ).colorScheme.primaryContainer.withValues(alpha: 0.6)
              : Theme.of(context).colorScheme.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12.r),
            side: BorderSide(
              color: isSelected
                  ? Theme.of(context).colorScheme.primary
                  : Theme.of(context).dividerColor.withValues(alpha: 0.2),
              width: isSelected ? 1.5 : 1,
            ),
          ),
          child: InkWell(
            onTap: () {
              if (item.isDirectory) {
                onLoadDirectory(item.entity.path);
              } else {
                onSelectedPathChange(isSelected ? null : item.entity.path);
              }
            },
            borderRadius: BorderRadius.circular(12.r),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
              child: Row(
                children: [
                  _LeadingIcon(item: item),
                  Gap(12.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.name,
                          style: GoogleFonts.outfit(
                            fontSize: 14.sp,
                            fontWeight: FontWeight.w600,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Gap(2.h),
                        Text(
                          item.isDirectory
                              ? "Folder • ${_formatDate(item.stat?.modified)}"
                              : "${_formatSize(item.stat?.size ?? 0)} • ${_formatDate(item.stat?.modified)}",
                          style: GoogleFonts.outfit(
                            fontSize: 11.sp,
                            color: Theme.of(
                              context,
                            ).colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: Icon(
                      isSelected
                          ? Icons.check_circle_rounded
                          : Icons.radio_button_unchecked_rounded,
                      color: isSelected
                          ? Theme.of(context).colorScheme.primary
                          : Theme.of(context).colorScheme.outline,
                    ),
                    onPressed: () {
                      onSelectedPathChange(
                        isSelected ? null : item.entity.path,
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  String _formatSize(int bytes) {
    if (bytes <= 0) return "0 B";
    const suffixes = ["B", "KB", "MB", "GB", "TB"];
    var i = (log(bytes) / log(1024)).floor();
    return '${(bytes / pow(1024, i)).toStringAsFixed(1)} ${suffixes[i]}';
  }

  String _formatDate(DateTime? date) {
    if (date == null) return "Unknown";
    return DateFormat('yyyy-MM-dd HH:mm').format(date);
  }
}

class _LeadingIcon extends StatelessWidget {
  const _LeadingIcon({required this.item});

  final FileItem item;

  @override
  Widget build(BuildContext context) {
    if (item.isDirectory) {
      return Container(
        padding: EdgeInsets.all(8.r),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(8.r),
        ),
        child: Icon(
          Icons.folder_rounded,
          color: Theme.of(context).colorScheme.primary,
          size: 24.sp,
        ),
      );
    }

    final ext = p.extension(item.entity.path).toLowerCase();
    final isDatabase = ext == '.db' || ext == '.sqlite' || ext == '.sqlite3';

    return Container(
      padding: EdgeInsets.all(8.r),
      decoration: BoxDecoration(
        color: isDatabase
            ? Colors.orange.withValues(alpha: 0.1)
            : Theme.of(context).colorScheme.outline.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8.r),
      ),
      child: Icon(
        isDatabase ? Icons.storage_rounded : Icons.insert_drive_file_rounded,
        color: isDatabase
            ? Colors.orange
            : Theme.of(context).colorScheme.outline,
        size: 24.sp,
      ),
    );
  }
}
