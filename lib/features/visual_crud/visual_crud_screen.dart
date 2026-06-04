import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:dblite/theme/theme.dart';
import '../database_explorer/explorer_state.dart';
import '../database_explorer/schema_models.dart';
import 'crud_form_fields.dart';
import 'visual_crud_state.dart';

class VisualCrudScreen extends ConsumerStatefulWidget {
  const VisualCrudScreen({super.key});

  @override
  ConsumerState<VisualCrudScreen> createState() => _VisualCrudScreenState();
}

class _VisualCrudScreenState extends ConsumerState<VisualCrudScreen> {
  final _formKey = GlobalKey<FormState>();
  late String _tableName;
  Map<String, Object?>? _originalRow; // original row data (if editing)
  bool _isInit = false;

  final Map<String, TextEditingController> _controllers = {};
  final Map<String, bool> _nullFlags = {};
  List<ColumnSchemaModel> _columns = [];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_isInit) {
      final args = GoRouterState.of(context).extra as Map<String, dynamic>;
      _tableName = args['table'] as String;
      _originalRow = args['row'] as Map<String, Object?>?;

      _loadColumnsAndPrefill();
      _isInit = true;
    }
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  void _loadColumnsAndPrefill() {
    final explorerState = ref.read(explorerProvider);
    _columns = explorerState.tableSchemas[_tableName] ?? [];

    for (final col in _columns) {
      final colName = col.name;
      _controllers[colName] = TextEditingController();

      if (_originalRow != null) {
        // Edit mode - prefill values
        final value = _originalRow![colName];
        if (value == null) {
          _nullFlags[colName] = true;
          _controllers[colName]!.text = '';
        } else {
          _nullFlags[colName] = false;
          _controllers[colName]!.text = value.toString();
        }
      } else {
        // Insert mode - default values
        _nullFlags[colName] = false;
        if (col.defaultValue != null) {
          // Strip enclosing quotes from default value if present
          var defVal = col.defaultValue!;
          if ((defVal.startsWith("'") && defVal.endsWith("'")) ||
              (defVal.startsWith('"') && defVal.endsWith('"'))) {
            defVal = defVal.substring(1, defVal.length - 1);
          }
          _controllers[colName]!.text = defVal;
        } else {
          _controllers[colName]!.text = '';
        }
      }
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final valuesMap = <String, Object?>{};

    for (final col in _columns) {
      final colName = col.name;
      final isNull = _nullFlags[colName] ?? false;

      // Handle autoincrement pk on insert: skip it
      final isEditMode = _originalRow != null;
      final isAutoIncrementPk =
          col.isPrimaryKey && col.type.contains('INT') && !isEditMode;
      if (isAutoIncrementPk) continue;

      if (isNull) {
        valuesMap[colName] = null;
      } else {
        final textValue = _controllers[colName]!.text.trim();
        if (textValue.isEmpty && col.defaultValue != null) {
          // If empty and default exists, skip inserting it to let SQLite use default
          continue;
        }

        // Parse types to match SQLite storage classes
        if (col.type.contains('INT')) {
          valuesMap[colName] = int.tryParse(textValue) ?? 0;
        } else if (col.type.contains('REAL') ||
            col.type.contains('NUM') ||
            col.type.contains('DOUBLE')) {
          valuesMap[colName] = double.tryParse(textValue) ?? 0.0;
        } else {
          valuesMap[colName] = textValue;
        }
      }
    }

    try {
      final crudController = ref.read(visualCrudControllerProvider.notifier);
      if (_originalRow == null) {
        await crudController.insertRecord(_tableName, valuesMap);
      } else {
        await crudController.updateRecord(
          _tableName,
          valuesMap,
          _originalRow!,
          _columns,
        );
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _originalRow == null
                  ? 'Record added successfully'
                  : 'Record updated successfully',
            ),
            backgroundColor: AppTheme.accentColor,
          ),
        );
        Navigator.pop(context); // Go back and refresh list
      }
    } catch (e) {
      if (mounted) {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Save Failed'),
            content: Text(e.toString()),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('OK'),
              ),
            ],
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final crudState = ref.watch(visualCrudControllerProvider);
    final isEditMode = _originalRow != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditMode ? 'Edit Record' : 'Add Record'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: crudState.maybeWhen(
        loading: () => const Center(child: CircularProgressIndicator()),
        orElse: () => SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Content Scroll View
              Expanded(
                child: SingleChildScrollView(
                  padding: EdgeInsets.all(20.r),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Table: $_tableName',
                          style: TextStyle(
                            fontSize: 14.sp,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.primaryColor,
                          ),
                        ),
                        SizedBox(height: 16.h),

                        CrudFormFields(
                          columns: _columns,
                          initialRow: _originalRow,
                          controllers: _controllers,
                          nullFlags: _nullFlags,
                          onNullToggle: (colName, isNull) {
                            setState(() {
                              _nullFlags[colName] = isNull;
                              if (isNull) {
                                _controllers[colName]!.text = '';
                              }
                            });
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // Bottom Save Bar
              Container(
                padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 12.h),
                decoration: BoxDecoration(
                  color: Theme.of(context).cardColor,
                  border: Border(
                    top: BorderSide(
                      color: Theme.of(
                        context,
                      ).dividerColor.withValues(alpha: 0.1),
                    ),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(context),
                        style: OutlinedButton.styleFrom(
                          padding: EdgeInsets.symmetric(vertical: 14.h),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12.r),
                          ),
                        ),
                        child: const Text('Cancel'),
                      ),
                    ),
                    SizedBox(width: 12.w),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: _save,
                        style: ElevatedButton.styleFrom(
                          padding: EdgeInsets.symmetric(vertical: 14.h),
                          backgroundColor: AppTheme.primaryColor,
                        ),
                        child: Text(
                          isEditMode ? 'Update' : 'Insert',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
