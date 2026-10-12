part of 'custom_explorer.dart';

class _CustomExplorerBottomBar extends StatelessWidget {
  const _CustomExplorerBottomBar({
    required this.isSelected,
    this.selectionName,
    required this.onlyFolder,
    this.currentPath,
    this.selectedPath,
  });

  final bool isSelected;
  final String? selectionName;
  final String? currentPath;
  final String? selectedPath;
  final bool onlyFolder;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(16.r),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border(
          top: BorderSide(
            color: Theme.of(context).dividerColor.withValues(alpha: 0.3),
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  onlyFolder
                      ? Icons.folder_open_rounded
                      : Icons.file_present_rounded,
                  size: 20.sp,
                  color: isSelected
                      ? Theme.of(context).colorScheme.primary
                      : Theme.of(context).colorScheme.outline,
                ),
                Gap(8.w),
                Expanded(
                  child: Text(
                    isSelected
                        ? "Selected: ${selectionName == "0" ? "Root" : selectionName}"
                        : onlyFolder
                        ? "Current Folder: ${currentPath != null ? p.basename(currentPath!) : ''}"
                        : "Select a file to continue",
                    style: GoogleFonts.outfit(
                      fontSize: 13.sp,
                      fontWeight: isSelected
                          ? FontWeight.w600
                          : FontWeight.normal,
                      color: isSelected
                          ? Theme.of(context).colorScheme.onSurface
                          : Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            Gap(12.h),
            SizedBox(
              height: 50.h,
              child: FilledButton(
                onPressed: (onlyFolder || isSelected)
                    ? () {
                        final pathToReturn =
                            selectedPath ?? (onlyFolder ? currentPath : null);
                        if (pathToReturn != null) {
                          context.pop(pathToReturn);
                        } else {
                          MyToast.error("Please select a file to continue");
                        }
                      }
                    : null,
                child: Text(onlyFolder ? "Select Folder" : "Confirm Selection"),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
