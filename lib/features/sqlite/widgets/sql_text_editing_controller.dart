import 'package:flutter/material.dart';

class SqlTextEditingController extends TextEditingController {
  final Set<String> tableNames;

  SqlTextEditingController({super.text, required this.tableNames});

  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    TextStyle? style,
    required bool withComposing,
  }) {
    final textVal = text;
    if (textVal.isEmpty) return TextSpan(style: style);

    final isDark = Theme.of(context).brightness == Brightness.dark;

    final keywordColor = isDark ? const Color(0xFF569CD6) : const Color(0xFF0451A5);
    final stringColor = isDark ? const Color(0xFFCE9178) : const Color(0xFFA31515);
    final numberColor = isDark ? const Color(0xFFB5CEA8) : const Color(0xFF098658);
    final commentColor = isDark ? const Color(0xFF6A9955) : const Color(0xFF008000);
    final tableNameColor = isDark ? const Color(0xFF4EC9B0) : const Color(0xFF267F99);

    final List<TextSpan> children = [];

    // Consolidated regex:
    // group 1: single line comment (-- comment)
    // group 2: multiline comment (/* comment */)
    // group 3: single quoted string ('string')
    // group 4: double quoted string ("string")
    // group 5: sql keywords
    // group 6: numbers
    // group 7: alphanumeric words (identifiers)
    final pattern = RegExp(
      r'(--[^\n]*)|(/\*[\s\S]*?\*/)|(\u0027[^\u0027]*\u0027)|(\u0022[^\u0022]*\u0022)|\b(SELECT|INSERT|UPDATE|DELETE|FROM|WHERE|JOIN|LEFT|RIGHT|INNER|OUTER|ON|GROUP|BY|ORDER|HAVING|LIMIT|CREATE|TABLE|DROP|ALTER|INDEX|INTO|VALUES|SET|AND|OR|NOT|IN|LIKE|IS|NULL|PRIMARY|KEY|FOREIGN|REFERENCES|AUTOINCREMENT|INTEGER|TEXT|REAL|BLOB|NUMERIC|DEFAULT|CHECK|UNIQUE|PRAGMA|AS|UNION|ALL|EXISTS|BETWEEN|CASE|WHEN|THEN|ELSE|END|INT|VARCHAR|BOOLEAN|DATE|DATETIME|DOUBLE|FLOAT|DECIMAL|TIMESTAMP|CHAR|TINYINT|SMALLINT|BIGINT)\b|\b([0-9]+(?:\.[0-9]+)?)\b|\b([a-zA-Z_][a-zA-Z0-9_]*)\b',
      caseSensitive: false,
    );

    int lastMatchEnd = 0;

    for (final Match match in pattern.allMatches(textVal)) {
      if (match.start > lastMatchEnd) {
        children.add(
          TextSpan(
            text: textVal.substring(lastMatchEnd, match.start),
            style: style,
          ),
        );
      }

      final matchText = match.group(0)!;
      TextStyle? matchStyle;

      if (match.group(1) != null || match.group(2) != null) {
        // Comment
        matchStyle = TextStyle(
          color: commentColor,
          fontStyle: FontStyle.italic,
        );
      } else if (match.group(3) != null || match.group(4) != null) {
        // String literal
        matchStyle = TextStyle(color: stringColor);
      } else if (match.group(5) != null) {
        // SQL Keyword
        matchStyle = TextStyle(
          color: keywordColor,
          fontWeight: FontWeight.bold,
        );
      } else if (match.group(6) != null) {
        // Number
        matchStyle = TextStyle(color: numberColor);
      } else if (match.group(7) != null) {
        // Table Name or identifier
        final word = match.group(7)!;
        if (tableNames.contains(word)) {
          matchStyle = TextStyle(
            color: tableNameColor,
            fontWeight: FontWeight.w600,
          );
        }
      }

      children.add(TextSpan(
        text: matchText,
        style: style != null && matchStyle != null
            ? style.merge(matchStyle)
            : (matchStyle ?? style),
      ));
      lastMatchEnd = match.end;
    }

    if (lastMatchEnd < textVal.length) {
      children.add(
        TextSpan(text: textVal.substring(lastMatchEnd), style: style),
      );
    }

    return TextSpan(style: style, children: children);
  }
}
