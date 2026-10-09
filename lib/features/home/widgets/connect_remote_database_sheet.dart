import 'package:dblite/core/database/database_engine.dart';
import 'package:dblite/core/database/database_engine_factory.dart';
import 'package:dblite/core/utils/my_toast.dart';
import 'package:dblite/core/widgets/custom_text_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:dblite/features/home/providers/db_history_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

Future<void> showConnectRemoteDatabaseSheet(BuildContext context) async {
  await showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useRootNavigator: true,
    showDragHandle: true,
    builder: (context) => const _ConnectRemoteDatabaseSheet(),
  );
}

class _ConnectRemoteDatabaseSheet extends ConsumerStatefulWidget {
  const _ConnectRemoteDatabaseSheet();

  @override
  ConsumerState<_ConnectRemoteDatabaseSheet> createState() =>
      _ConnectRemoteDatabaseSheetState();
}

class _ConnectRemoteDatabaseSheetState
    extends ConsumerState<_ConnectRemoteDatabaseSheet> {
  final _formKey = GlobalKey<FormState>();

  DatabaseEngineType _selectedEngine = DatabaseEngineType.postgresql;
  final _nameController = TextEditingController(text: 'My Database');
  final _hostController = TextEditingController(text: 'localhost');
  final _portController = TextEditingController(text: '5432');
  final _dbNameController = TextEditingController(text: 'postgres');
  final _userController = TextEditingController(text: 'postgres');
  final _passController = TextEditingController();
  final _uriController = TextEditingController();
  bool _useSsl = true;
  bool _isTesting = false;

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
        _uriController.text = 'mongodb://localhost:27017/admin';
      }
    });
  }

  DatabaseConnectionConfig _buildConfig() {
    return DatabaseConnectionConfig(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: _nameController.text.trim(),
      engineType: _selectedEngine,
      host: _hostController.text.trim(),
      port: int.tryParse(_portController.text.trim()) ??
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
        MyToast.success('Connection successful! Connected to ${_selectedEngine.name}.');
      } else {
        MyToast.error('Could not connect to database. Please verify host, port, and credentials.');
      }
    } catch (e) {
      MyToast.error('Connection failed: ${e.toString()}');
    } finally {
      if (mounted) setState(() => _isTesting = false);
    }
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
                      color: _selectedEngine.accentColor.withValues(alpha: 0.15),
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
                          "Connect Remote Database",
                          style: GoogleFonts.outfit(
                            fontSize: 18.sp,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          "Direct TCP Client (PostgreSQL, MySQL, MongoDB)",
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

              // Engine Selector Chips
              Text(
                "Database Engine",
                style: GoogleFonts.outfit(fontSize: 13.sp, fontWeight: FontWeight.w600),
              ),
              Gap(8.h),
              Wrap(
                spacing: 8.w,
                children: [
                  DatabaseEngineType.postgresql,
                  DatabaseEngineType.mysql,
                  DatabaseEngineType.mongodb,
                ].map((engine) {
                  final isSelected = _selectedEngine == engine;
                  return ChoiceChip(
                    label: Text(engine.name),
                    selected: isSelected,
                    onSelected: (_) => _onEngineChanged(engine),
                    selectedColor: engine.accentColor.withValues(alpha: 0.25),
                    avatar: Icon(
                      Icons.dns_rounded,
                      size: 16.sp,
                      color: isSelected ? engine.accentColor : Colors.grey,
                    ),
                  );
                }).toList(),
              ),
              Gap(16.h),

              CustomTextField(
                controller: _nameController,
                labelText: "Connection Name",
                hintText: "e.g. Production RDS",
                validator: (val) => val == null || val.isEmpty ? "Required" : null,
              ),
              Gap(12.h),

              if (_selectedEngine == DatabaseEngineType.mongodb) ...[
                CustomTextField(
                  controller: _uriController,
                  labelText: "MongoDB Connection URI",
                  hintText: "mongodb+srv://user:pass@cluster.mongodb.net/dbname",
                  validator: (val) => val == null || val.isEmpty ? "Required" : null,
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
                        validator: (val) => val == null || val.isEmpty ? "Required" : null,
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
                        validator: (val) => val == null || val.isEmpty ? "Required" : null,
                      ),
                    ),
                  ],
                ),
                Gap(12.h),
                CustomTextField(
                  controller: _dbNameController,
                  labelText: "Database Name",
                  hintText: "Database name",
                  validator: (val) => val == null || val.isEmpty ? "Required" : null,
                ),
                Gap(12.h),
                Row(
                  children: [
                    Expanded(
                      child: CustomTextField(
                        controller: _userController,
                        labelText: "Username",
                        hintText: "Username",
                      ),
                    ),
                    Gap(8.w),
                    Expanded(
                      child: CustomTextField(
                        controller: _passController,
                        labelText: "Password",
                        hintText: "Password",
                        obscureText: true,
                      ),
                    ),
                  ],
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
                              child: const CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.bolt_rounded),
                      label: const Text("Test Connection"),
                    ),
                  ),
                  Gap(12.w),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () {
                        if (_formKey.currentState!.validate()) {
                          final config = _buildConfig();
                          final path = config.connectionUri ??
                              '${config.engineType.name}://${config.host ?? "localhost"}:${config.port}/${config.databaseName}';
                          ref.read(dbHistoryProvider.notifier).saveHistory(
                                dbName: '${config.name} (${config.engineType.name})',
                                dbPath: path,
                              );
                          MyToast.success("Connection saved!");
                          context.pop();
                        }
                      },
                      icon: const Icon(Icons.check_rounded),
                      label: const Text("Save & Connect"),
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
