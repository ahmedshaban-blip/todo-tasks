/// Where the user's preferences are kept.
///
/// The domain knows how to read and write the values; how they are stored, and
/// in what file, is the data layer's business.
abstract class SettingsRepository {
  Future<Map<String, Object?>> load();

  Future<void> save(Map<String, Object?> values);
}
