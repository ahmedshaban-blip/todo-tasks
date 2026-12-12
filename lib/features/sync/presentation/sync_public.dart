library;

/// The part of the sync feature other features are allowed to use.
///
/// The settings sheet shows the account panel, and the account panel needs the
/// sync status chip and the sentence that goes with a status. Rather than let
/// settings reach into sync's widgets, this file names what is public: if it is
/// not exported here, it is sync's own business.
export 'package:todo_tasks/features/sync/presentation/sync_status_text.dart';
export 'package:todo_tasks/features/sync/presentation/widgets/sync_status_chip.dart';
