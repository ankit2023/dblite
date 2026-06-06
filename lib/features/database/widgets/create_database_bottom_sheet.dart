import 'package:dblite/core/utils/form_validators.dart';
import 'package:dblite/features/database/providers/db_name_provider.dart';
import 'package:dblite/core/widgets/custom_text_field.dart';
import 'package:dblite/features/database/providers/db_path_provider.dart';
import 'package:dblite/features/database/providers/form_key_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:gap/gap.dart';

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
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () async {
                    if (!(formKey.currentState?.validate() ?? false)) return;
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
