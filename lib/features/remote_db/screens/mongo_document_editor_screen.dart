import 'dart:convert';
import 'package:dblite/config/routes/app_routes.dart';
import 'package:dblite/core/utils/my_toast.dart';
import 'package:dblite/features/remote_db/widgets/mongo_code_editor.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

class MongoDocumentEditorArgs {
  final String collectionName;
  final Map<String, dynamic>? initialDocument;
  final bool isEdit;
  final Future<bool> Function(Map<String, dynamic> document)? onSave;

  const MongoDocumentEditorArgs({
    required this.collectionName,
    this.initialDocument,
    this.isEdit = false,
    this.onSave,
  });
}

class MongoDocumentEditorScreen extends StatefulWidget {
  final String collectionName;
  final Map<String, dynamic>? initialDocument;
  final bool isEdit;
  final Future<bool> Function(Map<String, dynamic> document)? onSave;

  const MongoDocumentEditorScreen({
    super.key,
    required this.collectionName,
    this.initialDocument,
    this.isEdit = false,
    this.onSave,
  });

  static Future<bool?> push(
    BuildContext context, {
    required String collectionName,
    Map<String, dynamic>? initialDocument,
    bool isEdit = false,
    Future<bool> Function(Map<String, dynamic> document)? onSave,
  }) {
    try {
      return context.pushNamed<bool>(
        AppRoutes.mongoDocEditor.name,
        extra: MongoDocumentEditorArgs(
          collectionName: collectionName,
          initialDocument: initialDocument,
          isEdit: isEdit,
          onSave: onSave,
        ),
      );
    } catch (_) {
      return Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (_) => MongoDocumentEditorScreen(
            collectionName: collectionName,
            initialDocument: initialDocument,
            isEdit: isEdit,
            onSave: onSave,
          ),
        ),
      );
    }
  }

  @override
  State<MongoDocumentEditorScreen> createState() =>
      _MongoDocumentEditorScreenState();
}

class _MongoDocumentEditorScreenState extends State<MongoDocumentEditorScreen> {
  late final TextEditingController _jsonController;
  String? _jsonError;
  bool _isValidJson = true;
  bool _isSaving = false;

  static const Color mongoGreen = Color(0xFF13AA52);

  @override
  void initState() {
    super.initState();
    String initialText = '{}';
    if (widget.initialDocument != null) {
      final docCopy = Map<String, dynamic>.from(widget.initialDocument!);
      try {
        const encoder = JsonEncoder.withIndent('  ');
        initialText = encoder.convert(docCopy);
      } catch (_) {
        initialText = docCopy.toString();
      }
    }

    _jsonController = TextEditingController(text: initialText);
    _validateJson(initialText);
  }

  @override
  void dispose() {
    _jsonController.dispose();
    super.dispose();
  }

  void _validateJson(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) {
      setState(() {
        _isValidJson = false;
        _jsonError = "JSON cannot be empty";
      });
      return;
    }

    try {
      final decoded = jsonDecode(trimmed);
      if (decoded is! Map<String, dynamic>) {
        setState(() {
          _isValidJson = false;
          _jsonError = "Document must be a JSON object (enclosed in { ... })";
        });
      } else {
        setState(() {
          _isValidJson = true;
          _jsonError = null;
        });
      }
    } catch (e) {
      setState(() {
        _isValidJson = false;
        _jsonError = e.toString().replaceFirst("FormatException: ", "");
      });
    }
  }

  void _beautifyJson() {
    try {
      final decoded = jsonDecode(_jsonController.text.trim());
      const encoder = JsonEncoder.withIndent('  ');
      _jsonController.text = encoder.convert(decoded);
      _validateJson(_jsonController.text);
      MyToast.success("Formatted JSON");
    } catch (_) {
      MyToast.error("Fix JSON syntax before formatting");
    }
  }

  Future<void> _submit() async {
    _validateJson(_jsonController.text);
    if (!_isValidJson) {
      MyToast.error("Please resolve JSON syntax errors first");
      return;
    }

    if (widget.onSave == null) {
      Navigator.pop(context, true);
      return;
    }

    setState(() => _isSaving = true);
    try {
      final map =
          jsonDecode(_jsonController.text.trim()) as Map<String, dynamic>;
      final ok = await widget.onSave!(map);
      if (ok && mounted) {
        MyToast.success(
          widget.isEdit
              ? "Document updated successfully"
              : "Document inserted successfully",
        );
        Navigator.pop(context, true);
      } else if (mounted) {
        MyToast.error("Failed to save document");
      }
    } catch (e) {
      if (mounted) MyToast.error("Error: $e");
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor:
          isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
      appBar: AppBar(
        titleSpacing: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.isEdit ? "Edit Document" : "New Document",
              style: GoogleFonts.outfit(
                fontWeight: FontWeight.bold,
                fontSize: 17.sp,
              ),
            ),
            Text(
              "Collection: ${widget.collectionName}",
              style: GoogleFonts.outfit(
                fontSize: 12.sp,
                color: isDark ? Colors.grey[400] : Colors.grey[600],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.auto_fix_high_rounded),
            tooltip: "Format JSON",
            onPressed: _beautifyJson,
          ),
          Padding(
            padding: EdgeInsets.only(right: 12.w, left: 4.w),
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: mongoGreen,
                padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 8.h),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10.r),
                ),
              ),
              onPressed: (_isValidJson && !_isSaving) ? _submit : null,
              icon: _isSaving
                  ? SizedBox(
                      width: 14.r,
                      height: 14.r,
                      child: const CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.check_rounded, size: 18),
              label: Text(
                widget.isEdit ? "Update" : "Save",
                style: GoogleFonts.outfit(
                  fontWeight: FontWeight.w600,
                  fontSize: 13.sp,
                ),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Real-time JSON validation banner (full width edge-to-edge)
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
              decoration: BoxDecoration(
                color: _isValidJson
                    ? Colors.green.withValues(alpha: 0.12)
                    : Colors.red.withValues(alpha: 0.12),
                border: Border(
                  bottom: BorderSide(
                    color: _isValidJson
                        ? Colors.green.withValues(alpha: 0.3)
                        : Colors.red.withValues(alpha: 0.3),
                  ),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    _isValidJson
                        ? Icons.check_circle_rounded
                        : Icons.error_outline_rounded,
                    size: 15.sp,
                    color: _isValidJson ? Colors.green : Colors.redAccent,
                  ),
                  Gap(8.w),
                  Expanded(
                    child: Text(
                      _isValidJson
                          ? "Valid JSON Syntax"
                          : (_jsonError ?? "Invalid JSON"),
                      style: GoogleFonts.outfit(
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w600,
                        color: _isValidJson ? Colors.green : Colors.redAccent,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),

            // Full Screen Width & Full Height Code Editor
            Expanded(
              child: MongoCodeEditor(
                controller: _jsonController,
                onChanged: _validateJson,
                onFormat: _beautifyJson,
                fillParent: true,
                hintText: '{}',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
