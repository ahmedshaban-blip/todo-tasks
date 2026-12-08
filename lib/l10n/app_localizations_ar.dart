// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appName => 'Todo Tasks';

  @override
  String get appTagline => 'مدير مهام يعمل بدون إنترنت';

  @override
  String get sidebarViews => 'العروض';

  @override
  String get navToday => 'اليوم';

  @override
  String get navUpcoming => 'القادمة';

  @override
  String get navCompleted => 'المكتملة';

  @override
  String get navOverdue => 'المتأخرة';

  @override
  String get navArchived => 'المؤرشفة';

  @override
  String get searchHint => 'ابحث في المهام';

  @override
  String searchResultsFor(String query) {
    return 'نتائج البحث عن «$query»';
  }

  @override
  String get searchNoResults => 'لا توجد نتائج مطابقة.';

  @override
  String get clearSearch => 'مسح البحث';

  @override
  String get addTask => 'أضف مهمة';

  @override
  String get quickAddHint => 'اكتب المهمة واضغط Enter';

  @override
  String get quickAddHelp => 'جرّب «اتصل بالبنك بكرة #فلوس !2»';

  @override
  String get newTask => 'مهمة جديدة';

  @override
  String get editTask => 'تعديل المهمة';

  @override
  String get taskTitle => 'العنوان';

  @override
  String get taskNotes => 'ملاحظات';

  @override
  String get scheduledDay => 'يوم التنفيذ';

  @override
  String get dueDate => 'تاريخ الاستحقاق';

  @override
  String get priority => 'الأولوية';

  @override
  String get status => 'الحالة';

  @override
  String get tags => 'الوسوم';

  @override
  String get checklist => 'قائمة الخطوات';

  @override
  String get addChecklistItem => 'أضف خطوة';

  @override
  String get addTag => 'أضف وسمًا';

  @override
  String get notesHint => 'أي تفاصيل تستحق التسجيل';

  @override
  String get titleHint => 'ما المطلوب إنجازه؟';

  @override
  String get save => 'حفظ';

  @override
  String get cancel => 'إلغاء';

  @override
  String get delete => 'حذف';

  @override
  String get archive => 'أرشفة';

  @override
  String get unarchive => 'إرجاع من الأرشيف';

  @override
  String get edit => 'تعديل';

  @override
  String get undo => 'تراجع';

  @override
  String get markDone => 'تحديد كمنجزة';

  @override
  String get markInProgress => 'بدء التنفيذ';

  @override
  String get markCancelled => 'إلغاء المهمة';

  @override
  String get markNotStarted => 'إرجاع إلى لم تبدأ';

  @override
  String get reopen => 'إعادة فتح';

  @override
  String get moveToToday => 'نقل إلى اليوم';

  @override
  String get moveToTomorrow => 'نقل إلى الغد';

  @override
  String get moreActions => 'مزيد من الإجراءات';

  @override
  String get close => 'إغلاق';

  @override
  String get pickDate => 'اختر تاريخًا';

  @override
  String get clearDate => 'مسح التاريخ';

  @override
  String get today => 'اليوم';

  @override
  String get tomorrow => 'غدًا';

  @override
  String get yesterday => 'أمس';

  @override
  String get noDate => 'بدون تاريخ';

  @override
  String scheduledFor(String date) {
    return 'مجدولة $date';
  }

  @override
  String dueOn(String date) {
    return 'تستحق $date';
  }

  @override
  String completedOn(String date) {
    return 'اكتملت $date';
  }

  @override
  String archivedOn(String date) {
    return 'أُرشفت $date';
  }

  @override
  String overdueSince(String date) {
    return 'متأخرة من $date';
  }

  @override
  String tasksCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مهمة',
      many: '$count مهمة',
      few: '$count مهام',
      two: 'مهمتان',
      one: 'مهمة واحدة',
      zero: 'لا مهام',
    );
    return '$_temp0';
  }

  @override
  String daysLate(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'متأخرة $count يوم',
      many: 'متأخرة $count يومًا',
      few: 'متأخرة $count أيام',
      two: 'متأخرة يومين',
      one: 'متأخرة يومًا واحدًا',
    );
    return '$_temp0';
  }

  @override
  String checklistProgress(int done, int total) {
    return '$done من $total خطوات';
  }

  @override
  String archivedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'أُرشفت $count مهمة',
      many: 'أُرشفت $count مهمة',
      few: 'أُرشفت $count مهام',
      two: 'أُرشفت مهمتان',
      one: 'أُرشفت مهمة واحدة',
    );
    return '$_temp0';
  }

  @override
  String get emptyToday => 'لا شيء مستحق اليوم. استمتع بالهدوء.';

  @override
  String get emptyUpcoming => 'لا شيء مجدول في الأيام القادمة.';

  @override
  String get emptyCompleted => 'لا مهام مكتملة بعد.';

  @override
  String get emptyOverdue => 'لا شيء متأخر. تمام.';

  @override
  String get emptyArchived => 'الأرشيف فارغ.';

  @override
  String get emptySearch => 'لا توجد مهمة مطابقة لما كتبته.';

  @override
  String get emptyFiltered => 'لا يوجد شيء هنا بعد.';

  @override
  String get moveAllOverdueToToday => 'انقل كل المتأخر إلى اليوم';

  @override
  String get archiveAllCompleted => 'أرشف كل المكتملة';

  @override
  String get confirmDeleteTitle => 'حذف هذه المهمة؟';

  @override
  String confirmDeleteBody(String title) {
    return 'ستُحذف «$title». يمكنك التراجع بـ Ctrl+Z.';
  }

  @override
  String confirmArchiveAllTitle(int count) {
    return 'أرشفة $count مهمة مكتملة؟';
  }

  @override
  String get confirmArchiveAllBody =>
      'ستنتقل إلى الأرشيف وتخرج من قائمة المكتملة.';

  @override
  String get taskAdded => 'أُضيفت المهمة';

  @override
  String get taskDeleted => 'حُذفت المهمة';

  @override
  String get taskArchived => 'أُرشفت المهمة';

  @override
  String get taskRestored => 'أُعيدت المهمة';

  @override
  String get undoDone => 'تم التراجع';

  @override
  String get movedToToday => 'نُقلت إلى اليوم';

  @override
  String get movedToTomorrow => 'نُقلت إلى الغد';

  @override
  String get tasksMoved => 'نُقلت المهام';

  @override
  String get nothingToUndo => 'لا شيء للتراجع عنه';

  @override
  String get settings => 'الإعدادات';

  @override
  String get language => 'اللغة';

  @override
  String get theme => 'المظهر';

  @override
  String get themeLight => 'فاتح';

  @override
  String get themeDark => 'داكن';

  @override
  String get themeSystem => 'حسب النظام';

  @override
  String get autoArchive => 'أرشفة المكتملة تلقائيًا';

  @override
  String autoArchiveHint(int days) {
    return 'نقل المكتملة إلى الأرشيف بعد $days يوم';
  }

  @override
  String get backups => 'النسخ الاحتياطية';

  @override
  String get backupNow => 'انسخ الآن';

  @override
  String get backupCreated => 'تم إنشاء نسخة احتياطية';

  @override
  String lastBackup(String date) {
    return 'آخر نسخة: $date';
  }

  @override
  String get restoreBackup => 'استعادة هذه النسخة';

  @override
  String get restoreDone => 'تمت الاستعادة';

  @override
  String get exportJson => 'تصدير إلى JSON';

  @override
  String get importJson => 'استيراد من JSON';

  @override
  String exportDone(String path) {
    return 'تم الحفظ في $path';
  }

  @override
  String importDone(int count) {
    return 'تم استيراد $count مهمة';
  }

  @override
  String importFailed(String error) {
    return 'فشل الاستيراد: $error';
  }

  @override
  String get importReplaceTitle => 'استبدال كل شيء؟';

  @override
  String importReplaceBody(int count) {
    return 'الملف يحتوي $count مهمة. هل تستبدل القائمة الحالية أم تدمجها؟';
  }

  @override
  String get importReplace => 'استبدال';

  @override
  String get importMerge => 'دمج';

  @override
  String dataFolder(String path) {
    return 'مجلد البيانات: $path';
  }

  @override
  String version(String version) {
    return 'الإصدار $version';
  }

  @override
  String get saved => 'تم الحفظ';

  @override
  String get commandPalette => 'لوحة الأوامر';

  @override
  String get commandHint => 'اكتب أمرًا…';

  @override
  String get cmdNewTask => 'مهمة جديدة';

  @override
  String get cmdGoToday => 'انتقل إلى اليوم';

  @override
  String get cmdGoUpcoming => 'انتقل إلى القادمة';

  @override
  String get cmdGoCompleted => 'انتقل إلى المكتملة';

  @override
  String get cmdGoOverdue => 'انتقل إلى المتأخرة';

  @override
  String get cmdGoArchived => 'انتقل إلى المؤرشفة';

  @override
  String get cmdToggleTheme => 'تبديل الفاتح والداكن';

  @override
  String get cmdSwitchLanguage => 'تبديل اللغة';

  @override
  String get cmdExport => 'تصدير المهام إلى JSON';

  @override
  String get cmdImport => 'استيراد المهام من JSON';

  @override
  String get cmdBackupNow => 'انسخ الآن';

  @override
  String get cmdSettings => 'فتح الإعدادات';

  @override
  String get cmdShortcuts => 'اختصارات الكيبورد';

  @override
  String get cmdArchiveAllCompleted => 'أرشف كل المكتملة';

  @override
  String get cmdMoveOverdue => 'انقل كل المتأخر إلى اليوم';

  @override
  String get shortcutsTitle => 'اختصارات الكيبورد';

  @override
  String get shortcutNewTask => 'مهمة جديدة';

  @override
  String get shortcutSearch => 'الانتقال إلى البحث';

  @override
  String get shortcutPalette => 'لوحة الأوامر';

  @override
  String get shortcutUndo => 'تراجع عن آخر تغيير';

  @override
  String get shortcutViews => 'تبديل العرض (1–5)';

  @override
  String get shortcutToggleDone => 'تحديد المهمة المختارة كمنجزة';

  @override
  String get shortcutEdit => 'تعديل المهمة المختارة';

  @override
  String get shortcutDelete => 'حذف المهمة المختارة';

  @override
  String get shortcutMoveSelection => 'تحريك الاختيار';

  @override
  String get shortcutClose => 'إغلاق نافذة أو مسح البحث';

  @override
  String get shortcutSettings => 'الإعدادات';

  @override
  String get shortcutHelp => 'إظهار هذه القائمة';

  @override
  String get statusNotStarted => 'لم تبدأ';

  @override
  String get statusInProgress => 'قيد التنفيذ';

  @override
  String get statusDone => 'منجزة';

  @override
  String get statusCancelled => 'ملغاة';

  @override
  String get priorityNone => 'بدون';

  @override
  String get priorityLow => 'منخفضة';

  @override
  String get priorityMedium => 'متوسطة';

  @override
  String get priorityHigh => 'عالية';

  @override
  String get tooltipToggleDone => 'تحديد كمنجزة (مسافة)';

  @override
  String get tooltipEdit => 'تعديل (Enter)';

  @override
  String get tooltipDelete => 'حذف (Del)';

  @override
  String get titleRequired => 'المهمة تحتاج عنوانًا';

  @override
  String exportFailed(String error) {
    return 'فشل التصدير: $error';
  }
}
