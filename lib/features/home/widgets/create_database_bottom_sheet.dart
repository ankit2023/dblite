import 'package:dblite/core/utils/form_validators.dart';
import 'package:dblite/core/widgets/custom_text_field.dart';
import 'package:dblite/features/home/widgets/folder_picker_tile.dart';
import 'package:dblite/features/sqlite/providers/sqlite_db_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

Future<void> showCreateDatabaseSheet(BuildContext context) async {
  await showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useRootNavigator: true,
    showDragHandle: true,
    builder: (context) {
      return _CreateDatabaseSheet();
    },
  );
}

class _CreateDatabaseSheet extends ConsumerStatefulWidget {
  const _CreateDatabaseSheet();

  @override
  ConsumerState<_CreateDatabaseSheet> createState() =>
      _CreateDatabaseSheetState();
}

class _CreateDatabaseSheetState extends ConsumerState<_CreateDatabaseSheet> {
  @override
  Widget build(BuildContext context) {
    final sqliteDbState = ref.watch(sqliteDbProvider);

    ref.listen(sqliteDbProvider, (previous, next) {
      if (mounted && next.openSqlEditor) context.pop();
    });

    return Form(
      key: formKey,
      child: Padding(
        padding: EdgeInsets.only(
          left: 16.w,
          right: 16.w,
          bottom: MediaQuery.of(context).viewInsets.bottom + 20.h,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              "Create Database",
              style: GoogleFonts.outfit(fontSize: 20.sp, fontWeight: FontWeight.bold),
            ),

            Gap(20.h),

            CustomTextField(
              controller: dbName,
              labelText: "Database Name",
              hintText: "Enter Database Name",
              suffixIcon: Padding(
                padding: EdgeInsets.symmetric(vertical: 12, horizontal: 6),
                child: Text(
                  ".db",
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              validator: FormValidators.validateRequiredField,
            ),

            Gap(20.h),

            FolderPickerTile(
              onSelect: _onSelectDbPath,
              selectedPath: selectedPath,
            ),

            Gap(20.h),

            SafeArea(
              top: false,
              child: SizedBox(
                height: 52.h,
                width: double.infinity,
                child: sqliteDbState.isLoading
                    ? Center(child: CircularProgressIndicator())
                    : FilledButton(
                        onPressed: _onCreateDatabase,
                        child: const Text("Create Database"),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  final dbName = TextEditingController(text: 'my_db');
  final formKey = GlobalKey<FormState>();
  String selectedPath = "/storage/emulated/0/dblite/";

  @override
  void dispose() {
    dbName.dispose();
    super.dispose();
  }

  void _onSelectDbPath(String path) {
    setState(() {
      selectedPath = path;
    });
  }

  void _onCreateDatabase() async {
    if (formKey.currentState?.validate() ?? false) {
      ref
          .read(sqliteDbProvider.notifier)
          .createDatabase(dbName: dbName.text.trim(), path: selectedPath);
    }
  }
}
