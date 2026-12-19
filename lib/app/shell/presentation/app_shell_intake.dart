part of 'app_shell.dart';

/// Text shared from another app, and taps on the home-screen widget.
///
/// Both end in the same place: the quick add field, holding an editable draft.
/// Nothing is saved until the person presses Enter, so a share is a starting
/// point rather than a task they did not agree to.
extension _IntakeOpen on _AppShellState {
  void wireIntake() {
    if (_intakeWired) return;
    _intakeWired = true;
    final intake = AppScope.of(context).shareIntake;
    if (intake == null) return;
    _intakeSub = intake.requests.listen(applyShareRequest);
    unawaited(
      intake.takeInitial().then((request) {
        if (request != null && mounted) applyShareRequest(request);
      }),
    );
  }

  void applyShareRequest(ShareRequest request) {
    final text = request.text;
    if (text != null) {
      final cleaned = trimSharedText(text);
      if (cleaned.isEmpty) return;
      if (!_showsQuickAdd) _view = TaskView.today;
      setSharedDraft(cleaned);
    } else if (request.quickAdd) {
      if (!_showsQuickAdd) _view = TaskView.today;
    }
    // The field is built on this frame, so the focus lands on the next one.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _quickAddFocus.requestFocus();
    });
  }
}
