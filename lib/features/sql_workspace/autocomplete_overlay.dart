import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:dblite/theme/theme.dart';

class AutocompleteOverlay extends StatefulWidget {
  final TextEditingController controller;
  final List<String> suggestions;
  final VoidCallback onSuggestionSelected;

  const AutocompleteOverlay({
    super.key,
    required this.controller,
    required this.suggestions,
    required this.onSuggestionSelected,
  });

  @override
  State<AutocompleteOverlay> createState() => _AutocompleteOverlayState();
}

class _AutocompleteOverlayState extends State<AutocompleteOverlay> {
  List<String> _filteredMatches = [];

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onTextChanged);
  }

  @override
  void didUpdateWidget(covariant AutocompleteOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onTextChanged);
      widget.controller.addListener(_onTextChanged);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onTextChanged);
    super.dispose();
  }

  void _onTextChanged() {
    if (!mounted) return;

    final text = widget.controller.text;
    final selectionIndex = widget.controller.selection.start;

    if (selectionIndex <= 0) {
      setState(() => _filteredMatches = []);
      return;
    }

    final currentWord = _getCurrentWord(text, selectionIndex).toUpperCase();
    if (currentWord.isEmpty) {
      setState(() => _filteredMatches = []);
      return;
    }

    final matches = widget.suggestions
        .where(
          (s) =>
              s.toUpperCase().startsWith(currentWord) &&
              s.toUpperCase() != currentWord,
        )
        .toList();

    setState(() {
      _filteredMatches = matches
          .take(15)
          .toList(); // limit to top 15 suggestions
    });
  }

  String _getCurrentWord(String text, int selectionIndex) {
    if (text.isEmpty || selectionIndex <= 0) return '';
    final beforeCursor = text.substring(0, selectionIndex);
    // Split by spaces, punctuation, math symbols, etc.
    final words = beforeCursor.split(RegExp(r'[\s(),;=+\-*/]'));
    return words.isEmpty ? '' : words.last;
  }

  void _insertSuggestion(String suggestion) {
    final text = widget.controller.text;
    final selection = widget.controller.selection;
    final beforeCursor = text.substring(0, selection.start);
    final afterCursor = text.substring(selection.end);

    // Find the start index of the current word
    // We search backwards for any character that is a word separator
    final wordRegExp = RegExp(r'[\s(),;=+\-*/]');
    final lastSeparatorIndex = beforeCursor.lastIndexOf(wordRegExp);

    final prefix = lastSeparatorIndex != -1
        ? beforeCursor.substring(0, lastSeparatorIndex + 1)
        : '';

    final newText = '$prefix$suggestion $afterCursor';

    widget.controller.value = TextEditingValue(
      text: newText,
      selection: TextSelection.collapsed(
        offset: prefix.length + suggestion.length + 1,
      ),
    );

    widget.onSuggestionSelected();
    setState(() {
      _filteredMatches = [];
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_filteredMatches.isEmpty) return const SizedBox.shrink();

    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      height: 40.h,
      width: double.infinity,
      decoration: BoxDecoration(
        color: isDark ? AppTheme.darkSurface : Colors.white,
        border: Border(
          top: BorderSide(color: isDark ? Colors.white10 : Colors.black12),
          bottom: BorderSide(color: isDark ? Colors.white10 : Colors.black12),
        ),
      ),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
        itemCount: _filteredMatches.length,
        itemBuilder: (context, index) {
          final suggestion = _filteredMatches[index];
          final isKeyword = suggestion == suggestion.toUpperCase();

          return Padding(
            padding: EdgeInsets.symmetric(horizontal: 4.w),
            child: InkWell(
              onTap: () => _insertSuggestion(suggestion),
              borderRadius: BorderRadius.circular(8.r),
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 12.w),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isKeyword
                      ? AppTheme.primaryColor.withValues(alpha: 0.08)
                      : (isDark
                            ? Colors.white.withValues(alpha: 0.04)
                            : Colors.black.withValues(alpha: 0.03)),
                  borderRadius: BorderRadius.circular(8.r),
                  border: Border.all(
                    color: isKeyword
                        ? AppTheme.primaryColor.withValues(alpha: 0.2)
                        : (isDark ? Colors.white10 : Colors.black12),
                  ),
                ),
                child: Text(
                  suggestion,
                  style: TextStyle(
                    fontFamily: isKeyword ? 'monospace' : null,
                    fontSize: 12.sp,
                    fontWeight: isKeyword ? FontWeight.bold : FontWeight.normal,
                    color: isKeyword
                        ? AppTheme.primaryColor
                        : (isDark ? Colors.white70 : Colors.black87),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
