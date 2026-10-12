import 'dart:convert';
import 'package:dblite/core/database/database_engine.dart';
import 'package:dblite/core/utils/my_toast.dart';
import 'package:dblite/features/remote_db/providers/remote_db_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:gap/gap.dart';
import 'package:google_fonts/google_fonts.dart';

class MongoTerminalSheet extends ConsumerStatefulWidget {
  final String? initialCommand;

  const MongoTerminalSheet({super.key, this.initialCommand});

  static Future<void> show(BuildContext context, {String? initialCommand}) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => MongoTerminalSheet(initialCommand: initialCommand),
    );
  }

  @override
  ConsumerState<MongoTerminalSheet> createState() => _MongoTerminalSheetState();
}

class _MongoTerminalSheetState extends ConsumerState<MongoTerminalSheet> {
  late final TextEditingController _commandController;
  UniversalQueryResult? _result;
  bool _isRunning = false;

  @override
  void initState() {
    super.initState();
    _commandController = TextEditingController(
      text: widget.initialCommand ?? '{\n  "ping": 1\n}',
    );
  }

  @override
  void dispose() {
    _commandController.dispose();
    super.dispose();
  }

  Future<void> _runCommand() async {
    final cmd = _commandController.text.trim();
    if (cmd.isEmpty) {
      MyToast.info("Please enter a MongoDB command");
      return;
    }

    setState(() {
      _isRunning = true;
      _result = null;
    });

    try {
      final res =
          await ref.read(remoteDbProvider.notifier).executeQuery(cmd);
      if (mounted) {
        setState(() {
          _result = res;
          _isRunning = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _result = UniversalQueryResult(error: e.toString());
          _isRunning = false;
        });
      }
    }
  }

  void _copy(String text) {
    Clipboard.setData(ClipboardData(text: text));
    MyToast.success("Copied to clipboard");
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final state = ref.watch(remoteDbProvider);

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.90,
      ),
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0F172A) : Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.35),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Gap(12.h),
          Center(
            child: Container(
              width: 38.w,
              height: 4.h,
              decoration: BoxDecoration(
                color: Colors.grey.withValues(alpha: 0.35),
                borderRadius: BorderRadius.circular(2.r),
              ),
            ),
          ),
          Gap(12.h),

          // Header
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 20.w),
            child: Row(
              children: [
                Container(
                  padding: EdgeInsets.all(8.r),
                  decoration: BoxDecoration(
                    color: const Color(0xFF13AA52).withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10.r),
                  ),
                  child: Icon(
                    Icons.terminal_rounded,
                    color: const Color(0xFF13AA52),
                    size: 20.sp,
                  ),
                ),
                Gap(12.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "MongoDB Console",
                        style: GoogleFonts.outfit(
                          fontSize: 17.sp,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        state.config?.databaseName ?? "Database Console",
                        style: GoogleFonts.outfit(
                          fontSize: 12.sp,
                          color: isDark ? Colors.grey[400] : Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          const Divider(),

          // Editor & Quick Actions
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 16.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(12.r),
                    border: Border.all(
                      color: isDark ? const Color(0xFF334155) : const Color(0xFFCBD5E1),
                    ),
                  ),
                  child: TextField(
                    controller: _commandController,
                    maxLines: 4,
                    minLines: 3,
                    style: GoogleFonts.firaCode(
                      fontSize: 13.sp,
                      color: isDark ? const Color(0xFFE2E8F0) : const Color(0xFF0F172A),
                    ),
                    decoration: InputDecoration(
                      hintText: '{\n  "find": "collection",\n  "filter": {}\n}',
                      hintStyle: GoogleFonts.firaCode(
                        fontSize: 12.sp,
                        color: Colors.grey,
                      ),
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.all(12.r),
                    ),
                  ),
                ),
                Gap(8.h),

                Row(
                  children: [
                    TextButton.icon(
                      onPressed: () {
                        final coll = state.activeTableOrCollection ?? "users";
                        _commandController.text =
                            '{\n  "find": "$coll",\n  "filter": {}\n}';
                      },
                      icon: const Icon(Icons.flash_on_rounded, size: 16),
                      label: const Text("Sample Find"),
                    ),
                    const Spacer(),
                    FilledButton.icon(
                      onPressed: _isRunning ? null : _runCommand,
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF13AA52),
                      ),
                      icon: _isRunning
                          ? SizedBox(
                              width: 14.r,
                              height: 14.r,
                              child: const CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.play_arrow_rounded),
                      label: const Text("Run Command"),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Gap(10.h),

          // Output
          if (_result != null) ...[
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.w),
              child: Row(
                children: [
                  Icon(
                    _result!.isSuccess ? Icons.check_circle_rounded : Icons.error_rounded,
                    color: _result!.isSuccess ? Colors.green : Colors.redAccent,
                    size: 16.sp,
                  ),
                  Gap(6.w),
                  Expanded(
                    child: Text(
                      _result!.isSuccess
                          ? "Command executed (${_result!.executionTimeMs} ms)"
                          : "Command Execution Failed",
                      style: GoogleFonts.outfit(
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w600,
                        color: _result!.isSuccess ? Colors.green : Colors.redAccent,
                      ),
                    ),
                  ),
                  if (_result!.isSuccess)
                    IconButton(
                      icon: const Icon(Icons.copy_rounded, size: 16),
                      tooltip: "Copy Result",
                      onPressed: () {
                        const encoder = JsonEncoder.withIndent('  ');
                        final text = encoder.convert(_result!.rows);
                        _copy(text);
                      },
                    ),
                ],
              ),
            ),
            Gap(6.h),

            Flexible(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 16.w),
                child: Container(
                  width: double.infinity,
                  padding: EdgeInsets.all(12.r),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(10.r),
                    border: Border.all(
                      color: _result!.isSuccess
                          ? (isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0))
                          : Colors.redAccent.withValues(alpha: 0.3),
                    ),
                  ),
                  child: SingleChildScrollView(
                    child: SelectableText(
                      _result!.error ??
                          const JsonEncoder.withIndent('  ').convert(_result!.rows),
                      style: GoogleFonts.firaCode(
                        fontSize: 12.sp,
                        color: _result!.error != null
                            ? Colors.redAccent
                            : (isDark ? const Color(0xFFE2E8F0) : const Color(0xFF0F172A)),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
          Gap(16.h),
        ],
      ),
    );
  }
}
