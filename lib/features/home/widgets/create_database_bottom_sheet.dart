import 'package:dblite/config/routes/app_routes.dart';
import 'package:dblite/core/extensions/error_formatter_ext.dart';
import 'package:dblite/core/utils/form_validators.dart';
import 'package:dblite/core/utils/my_toast.dart';
import 'package:dblite/features/home/providers/db_name_provider.dart';
import 'package:dblite/core/widgets/custom_text_field.dart';
import 'package:dblite/features/home/providers/db_path_provider.dart';
import 'package:dblite/features/home/providers/form_key_provider.dart';
import 'package:dblite/features/sqlite/providers/sqlite_db_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';
import 'package:sqflite/sqflite.dart';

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

class _CreateDatabaseSheet extends ConsumerWidget {
  const _CreateDatabaseSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dbName = ref.watch(dbNameProvider);
    final formKey = ref.watch(formKeyProvider);
    final dbPath = ref.watch(dbPathProvider);
    final dbPathNotifier = ref.read(dbPathProvider.notifier);
    final sqliteDbState = ref.watch(sqliteDbProvider);
    final sqliteDbNotifier = ref.read(sqliteDbProvider.notifier);

    ref.listen<AsyncValue<Database?>>(sqliteDbProvider, (previous, next) {
      next.whenOrNull(
        error: (error, stackTrace) {
          if (error.formattedMessage != null) {
            MyToast.error(error.formattedMessage!);
          }
        },
        data: (data) {
          if (data != null) {
            context.pop();
            context.goToSqlite();
          }
        },
      );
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
            const Text(
              "Create Database",
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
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

            InkWell(
              onTap: dbPathNotifier.changeDbPath,
              borderRadius: BorderRadius.circular(12.r),
              child: Padding(
                padding: EdgeInsets.all(8.0).r,
                child: Row(
                  children: [
                    Icon(
                      Icons.folder,
                      color: Theme.of(context).primaryColor,
                      size: 38.sp,
                    ),
                    Gap(12.w),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            "Select File Location",
                            style: TextStyle(
                              fontSize: 14.sp,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Gap(2.h),
                          Text(
                            dbPath.value ?? "",
                            style: TextStyle(
                              fontSize: 11.sp,
                              color: Theme.of(
                                context,
                              ).colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Gap(12.w),
                    if (dbPath.isLoading)
                      SizedBox(
                        width: 28.r,
                        height: 28.r,
                        child: CircularProgressIndicator(strokeWidth: 2.5),
                      )
                    else
                      Icon(
                        Icons.arrow_forward_ios_rounded,
                        color: Theme.of(context).primaryColor,
                        size: 20.sp,
                      ),
                  ],
                ),
              ),
            ),

            Gap(20.h),

            SafeArea(
              top: false,
              child: sqliteDbState.isLoading
                  ? Center(child: CircularProgressIndicator())
                  : SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: () async {
                          if (formKey.currentState?.validate() ?? false) {
                            sqliteDbNotifier.createDatabase();
                          }
                        },
                        child: const Text("Create Database"),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
