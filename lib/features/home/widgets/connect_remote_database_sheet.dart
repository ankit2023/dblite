import 'package:dblite/core/database/database_engine.dart';
import 'package:dblite/core/database/database_engine_factory.dart';
import 'package:dblite/core/utils/encryption_helper.dart';
import 'package:dblite/core/utils/my_toast.dart';
import 'package:dblite/core/widgets/custom_text_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:dblite/config/routes/app_routes.dart';
import 'package:dblite/features/home/models/db_history.dart';
import 'package:dblite/features/home/providers/db_history_provider.dart';
import 'package:dblite/features/home/widgets/database_details_sheet.dart';
import 'package:dblite/features/remote_db/providers/remote_db_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

Future<void> showConnectRemoteDatabaseSheet(
  BuildContext context, {
  DbHistory? existingHistory,
}) async {
  await showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useRootNavigator: true,
    showDragHandle: true,
    builder: (context) =>
        _ConnectRemoteDatabaseSheet(existingHistory: existingHistory),
  );
}

class _ConnectRemoteDatabaseSheet extends ConsumerStatefulWidget {
  final DbHistory? existingHistory;
  const _ConnectRemoteDatabaseSheet({this.existingHistory});

  @override
  ConsumerState<_ConnectRemoteDatabaseSheet> createState() =>
      _ConnectRemoteDatabaseSheetState();
}

class _ConnectRemoteDatabaseSheetState
    extends ConsumerState<_ConnectRemoteDatabaseSheet> {
  final _formKey = GlobalKey<FormState>();

  DatabaseEngineType _selectedEngine = DatabaseEngineType.postgresql;
  final _nameController = TextEditingController(text: '');
  final _hostController = TextEditingController(text: '');
  final _portController = TextEditingController(text: '5432');
  final _dbNameController = TextEditingController(text: 'postgres');
  final _userController = TextEditingController(text: 'postgres');
  final _passController = TextEditingController();
  final _uriController = TextEditingController();
  bool _useSsl = true;
  bool _isTesting = false;
  bool _obscurePassword = true;

  @override
  void initState() {
    super.initState();
    if (widget.existingHistory != null) {
      _initFromExisting(widget.existingHistory!);
    }
  }

  void _initFromExisting(DbHistory history) {
    final engine = detectDatabaseEngine(history);
    _selectedEngine = engine;
    final cleanName = history.dbName
        .replaceAll(RegExp(r'\s*\([^)]*\)$'), '')
        .trim();
    _nameController.text = cleanName;

    final uri = Uri.tryParse(history.dbPath);
    if (uri != null) {
      if (uri.scheme == 'mongodb' ||
          uri.scheme == 'mongodb+srv' ||
          engine == DatabaseEngineType.mongodb) {
        _uriController.text = EncryptionHelper.decryptUri(history.dbPath);
      } else {
        _hostController.text = uri.host.isNotEmpty ? uri.host : 'localhost';
        _portController.text = uri.hasPort
            ? uri.port.toString()
            : engine.defaultPort.toString();
        _dbNameController.text = uri.pathSegments.isNotEmpty
            ? uri.pathSegments.first
            : '';
        _useSsl = uri.queryParameters['sslmode'] != 'disable';
      }

      // Always populate username and decrypted password from stored userInfo
      if (uri.userInfo.isNotEmpty) {
        final parts = uri.userInfo.split(':');
        _userController.text = Uri.decodeComponent(parts.first);
        if (parts.length > 1) {
          final rawPass = Uri.decodeComponent(parts.sublist(1).join(':'));
          _passController.text = EncryptionHelper.decrypt(rawPass);
        } else {
          _passController.text = '';
        }
      } else {
        _userController.text = '';
        _passController.text = '';
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _hostController.dispose();
    _portController.dispose();
    _dbNameController.dispose();
    _userController.dispose();
    _passController.dispose();
    _uriController.dispose();
    super.dispose();
  }

  void _onEngineChanged(DatabaseEngineType engine) {
    setState(() {
      _selectedEngine = engine;
      _portController.text = engine.defaultPort.toString();
      if (engine == DatabaseEngineType.postgresql) {
        _userController.text = 'postgres';
        _dbNameController.text = 'postgres';
      } else if (engine == DatabaseEngineType.mysql) {
        _userController.text = 'root';
        _dbNameController.text = 'test';
      } else if (engine == DatabaseEngineType.mongodb) {
        _userController.text = '';
        _dbNameController.text = 'admin';
        _uriController.text = '';
      }
    });
  }

  DatabaseConnectionConfig _buildConfig() {
    return DatabaseConnectionConfig(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: _nameController.text.trim(),
      engineType: _selectedEngine,
      host: _hostController.text.trim(),
      port:
          int.tryParse(_portController.text.trim()) ??
          _selectedEngine.defaultPort,
      databaseName: _dbNameController.text.trim(),
      username: _userController.text.trim(),
      password: _passController.text.trim(),
      useSsl: _useSsl,
      connectionUri: _uriController.text.trim().isNotEmpty
          ? _uriController.text.trim()
          : null,
      lastAccessed: DateTime.now(),
    );
  }

  Future<void> _testConnection() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isTesting = true);

    try {
      final config = _buildConfig();
      final engine = DatabaseEngineFactory.create(config);
      final success = await engine.testConnection();
      if (success) {
        MyToast.success(
          'Connection successful! Connected to ${_selectedEngine.name}.',
        );
      } else {
        MyToast.error(
          'Could not connect to database. Please verify host, port, and credentials.',
        );
      }
    } catch (e) {
      final msg = e.toString().replaceFirst(RegExp(r'^Exception:\s*'), '');
      if (mounted &&
          (msg.contains('TLSV1_ALERT_INTERNAL_ERROR') ||
              msg.contains('Network Access') ||
              msg.contains('HandshakeException'))) {
        _showAtlasIpGuidanceDialog(msg);
      } else {
        MyToast.error('Connection failed: $msg');
      }
    } finally {
      if (mounted) setState(() => _isTesting = false);
    }
  }

  void _showAtlasIpGuidanceDialog(String detailedError) {
    showDialog(
      context: context,
      builder: (ctx) {
        final isDark = Theme.of(ctx).brightness == Brightness.dark;
        return AlertDialog(
          backgroundColor: isDark ? const Color(0xFF131B2E) : Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20.r),
          ),
          icon: Icon(
            Icons.shield_outlined,
            color: const Color(0xFF13AA52),
            size: 40.sp,
          ),
          title: Text(
            "MongoDB Atlas IP Whitelist Required",
            style: GoogleFonts.outfit(
              fontSize: 17.sp,
              fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.center,
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "MongoDB Atlas automatically rejects TLS handshakes until your current network IP is whitelisted in Atlas Network Access.",
                  style: GoogleFonts.outfit(
                    fontSize: 13.sp,
                    color: isDark ? Colors.grey[300] : Colors.grey[700],
                  ),
                ),
                Gap(14.h),
                Container(
                  padding: EdgeInsets.all(12.r),
                  decoration: BoxDecoration(
                    color: isDark
                        ? const Color(0xFF1E293B)
                        : const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(12.r),
                    border: Border.all(
                      color: isDark
                          ? const Color(0xFF334155)
                          : const Color(0xFFCBD5E1),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "How to fix in MongoDB Atlas:",
                        style: GoogleFonts.outfit(
                          fontSize: 13.sp,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF13AA52),
                        ),
                      ),
                      Gap(8.h),
                      _stepItem("1", "Log into cloud.mongodb.com"),
                      _stepItem(
                        "2",
                        "Go to Security > Network Access in left sidebar",
                      ),
                      _stepItem("3", 'Click "+ Add IP Address"'),
                      _stepItem(
                        "4",
                        'Select "Allow Access From Anywhere" (0.0.0.0/0) or "Add Current IP Address"',
                      ),
                      _stepItem(
                        "5",
                        "Click Confirm and wait 1 minute for Atlas to apply",
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          actions: [
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF13AA52),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10.r),
                ),
              ),
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text("Got it, I'll whitelist"),
            ),
          ],
        );
      },
    );
  }

  Widget _stepItem(String number, String text) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 2.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "$number. ",
            style: GoogleFonts.outfit(
              fontWeight: FontWeight.bold,
              fontSize: 12.sp,
            ),
          ),
          Expanded(
            child: Text(
              text,
              style: GoogleFonts.outfit(fontSize: 12.sp),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Form(
      key: _formKey,
      child: Padding(
        padding: EdgeInsets.only(
          left: 16.w,
          right: 16.w,
          bottom: MediaQuery.of(context).viewInsets.bottom + 20.h,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: EdgeInsets.all(8.r),
                    decoration: BoxDecoration(
                      color: _selectedEngine.accentColor.withValues(
                        alpha: 0.15,
                      ),
                      borderRadius: BorderRadius.circular(10.r),
                    ),
                    child: Icon(
                      Icons.cloud_sync_rounded,
                      color: _selectedEngine.accentColor,
                      size: 24.sp,
                    ),
                  ),
                  Gap(12.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.existingHistory != null
                              ? "Edit Connection"
                              : "Connect Remote Database",
                          style: GoogleFonts.outfit(
                            fontSize: 18.sp,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          widget.existingHistory != null
                              ? "${_selectedEngine.name} • Update credentials and settings"
                              : "Direct TCP Client (PostgreSQL, MySQL, MongoDB)",
                          style: GoogleFonts.outfit(
                            fontSize: 12.sp,
                            color: isDark ? Colors.grey[400] : Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              Gap(16.h),

              // Engine Selector Chips (hidden when editing an existing database)
              if (widget.existingHistory == null) ...[
                Text(
                  "Database Engine",
                  style: GoogleFonts.outfit(
                    fontSize: 13.sp,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Gap(8.h),
                Wrap(
                  spacing: 8.w,
                  children:
                      [
                        DatabaseEngineType.postgresql,
                        DatabaseEngineType.mysql,
                        DatabaseEngineType.mongodb,
                      ].map((engine) {
                        final isSelected = _selectedEngine == engine;
                        return ChoiceChip(
                          showCheckmark: false,
                          label: Text(engine.name),
                          selected: isSelected,
                          onSelected: (_) => _onEngineChanged(engine),
                          selectedColor: engine.accentColor,
                          avatar: Icon(
                            Icons.dns_rounded,
                            size: 16.sp,
                            color: isSelected ? Colors.white : null,
                          ),
                        );
                      }).toList(),
                ),
                Gap(16.h),
              ],

              CustomTextField(
                controller: _nameController,
                labelText: "Connection Name",
                hintText: "e.g. Production RDS",
                validator: (val) =>
                    val == null || val.isEmpty ? "Required" : null,
              ),
              Gap(12.h),

              if (_selectedEngine == DatabaseEngineType.mongodb) ...[
                CustomTextField(
                  controller: _uriController,
                  labelText: "MongoDB Connection URI",
                  hintText:
                      "mongodb+srv://user:pass@cluster.mongodb.net/dbname",
                  validator: (val) =>
                      val == null || val.isEmpty ? "Required" : null,
                ),
                Gap(12.h),
              ] else ...[
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: CustomTextField(
                        controller: _hostController,
                        labelText: "Host / Endpoint",
                        hintText: "db.example.com or IP",
                        validator: (val) =>
                            val == null || val.isEmpty ? "Required" : null,
                      ),
                    ),
                    Gap(8.w),
                    Expanded(
                      flex: 2,
                      child: CustomTextField(
                        controller: _portController,
                        labelText: "Port",
                        hintText: "5432",
                        keyboardType: TextInputType.number,
                        validator: (val) =>
                            val == null || val.isEmpty ? "Required" : null,
                      ),
                    ),
                  ],
                ),
                Gap(12.h),
                CustomTextField(
                  controller: _dbNameController,
                  labelText: "Database Name",
                  hintText: "Database name",
                  validator: (val) =>
                      val == null || val.isEmpty ? "Required" : null,
                ),
                Gap(12.h),
                CustomTextField(
                  controller: _userController,
                  labelText: "Username",
                  hintText: "Username",
                ),
                Gap(12.h),
                CustomTextField(
                  controller: _passController,
                  labelText: "Password",
                  hintText: "Password",
                  obscureText: _obscurePassword,
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscurePassword
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      size: 20.sp,
                    ),
                    onPressed: () =>
                        setState(() => _obscurePassword = !_obscurePassword),
                  ),
                ),
                Gap(8.h),
                SwitchListTile.adaptive(
                  value: _useSsl,
                  onChanged: (val) => setState(() => _useSsl = val),
                  title: const Text("Use SSL / TLS Encryption"),
                  subtitle: Text(
                    "Recommended for Cloud databases (Supabase, Neon, AWS)",
                    style: GoogleFonts.outfit(fontSize: 11.sp),
                  ),
                  contentPadding: EdgeInsets.zero,
                ),
              ],

              Gap(16.h),

              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _isTesting ? null : _testConnection,
                      icon: _isTesting
                          ? SizedBox(
                              width: 16.r,
                              height: 16.r,
                              child: const CircularProgressIndicator(
                                strokeWidth: 2,
                              ),
                            )
                          : const Icon(Icons.bolt_rounded),
                      label: const Text("Test Connection"),
                    ),
                  ),
                  Gap(12.w),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () async {
                        if (_formKey.currentState!.validate()) {
                          final config = _buildConfig();
                          final String path;
                          if (_selectedEngine == DatabaseEngineType.mongodb) {
                            final rawUri = _uriController.text.trim();
                            path = EncryptionHelper.encryptUri(rawUri);
                          } else {
                            final host = _hostController.text.trim().isNotEmpty
                                ? _hostController.text.trim()
                                : 'localhost';
                            final port =
                                int.tryParse(_portController.text.trim()) ??
                                _selectedEngine.defaultPort;
                            final dbName = _dbNameController.text.trim();
                            final username = _userController.text.trim();
                            final password = _passController.text.trim();
                            final encPass = password.isNotEmpty
                                ? EncryptionHelper.encrypt(password)
                                : null;

                            String? userInfo;
                            if (username.isNotEmpty) {
                              final encodedUser = Uri.encodeComponent(username);
                              userInfo = encPass != null
                                  ? '$encodedUser:${Uri.encodeComponent(encPass)}'
                                  : encodedUser;
                            } else if (encPass != null) {
                              userInfo = ':${Uri.encodeComponent(encPass)}';
                            }

                            final uri = Uri(
                              scheme: _selectedEngine.name,
                              userInfo: userInfo,
                              host: host,
                              port: port,
                              path: dbName.isNotEmpty ? '/$dbName' : null,
                              queryParameters: _useSsl
                                  ? null
                                  : {'sslmode': 'disable'},
                            );
                            path = uri.toString();
                          }
                          final dbName =
                              '${config.name} (${config.engineType.name})';

                          if (widget.existingHistory != null) {
                            final success = await ref
                                .read(dbHistoryProvider.notifier)
                                .updateHistory(
                                  id: widget.existingHistory!.id,
                                  dbName: dbName,
                                  dbPath: path,
                                );
                            if (success) {
                              MyToast.success("Connection updated!");
                              if (context.mounted) context.pop();
                            }
                          } else {
                            final success = await ref
                                .read(dbHistoryProvider.notifier)
                                .saveHistory(dbName: dbName, dbPath: path);
                            if (success) {
                              MyToast.success("Connection saved!");
                              if (context.mounted) {
                                context.pop();
                                final ok = await ref
                                    .read(remoteDbProvider.notifier)
                                    .connectAndOpen(config);
                                if (ok && context.mounted) {
                                  if (config.engineType ==
                                      DatabaseEngineType.mongodb) {
                                    context.goToMongo();
                                  } else {
                                    context.goToRemoteSql();
                                  }
                                } else if (!ok && context.mounted) {
                                  final err = ref.read(remoteDbProvider).error ??
                                      "Failed to connect to database";
                                  MyToast.error(err);
                                }
                              }
                            }
                          }
                        }
                      },
                      icon: const Icon(Icons.check_rounded),
                      label: Text(
                        widget.existingHistory != null
                            ? "Update"
                            : "Save & Connect",
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
