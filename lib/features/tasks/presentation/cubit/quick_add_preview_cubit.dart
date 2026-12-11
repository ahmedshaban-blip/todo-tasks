import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:todo_tasks/features/tasks/domain/quick_add_parser.dart';

/// What the quick-add field is about to create, shown as pills under the field.
/// Null means there is nothing to preview.
class QuickAddPreviewCubit extends Cubit<QuickAddResult?> {
  QuickAddPreviewCubit() : super(null);

  void show(QuickAddResult result) => emit(result);

  void clear() {
    if (state != null) emit(null);
  }
}
