/// The address of the Worker, and what counts as one.
///
/// The app ships pointing at the deployed Worker, so a fresh install goes
/// straight to sign-in: nobody has to know, type or paste a backend address to
/// use the app. The field in Settings is an override for someone who runs a
/// different Worker, their own deployment or `npm run dev` locally.
/// The address the app starts with, in one place: change this line when the
/// Worker is deployed. [CloudConfig.defaultWorkerUrl] is the same value, and
/// everything else reads it through there.
const String kDefaultWorkerUrl =
    'https://todo-tasks-api.ahmedshabanhassanahmed1234.workers.dev';

class CloudConfig {
  const CloudConfig._();

  /// The part of an address that means "somebody still has to fill this in".
  /// The shipped default no longer contains it, but a typed value that does is
  /// still refused rather than sent to a host that cannot exist.
  static const String placeholder = 'YOUR-SUBDOMAIN';

  static const String defaultWorkerUrl = kDefaultWorkerUrl;

  /// What `npm run dev` in `cloudflare/` serves, offered as a hint for testing
  /// against a Worker on the same machine.
  static const String localWorkerUrl = 'http://127.0.0.1:8787';

  /// True when the address still carries the part the user has to replace, or
  /// is empty. Nothing can be sent there.
  static bool isPlaceholder(String raw) {
    final text = raw.trim();
    return text.isEmpty || text.contains(placeholder);
  }

  /// Turns typed text into a base address, or null when it cannot be one.
  ///
  /// A bare host is accepted and given `https`, because that is what people
  /// paste out of the Cloudflare dashboard. Any path or query is dropped: the
  /// client builds every path itself, so `https://host/api/tasks` still means
  /// the host.
  static Uri? tryParse(String raw) {
    final text = raw.trim();
    if (text.isEmpty) return null;
    if (isPlaceholder(text)) return null;
    final withScheme = text.contains('://') ? text : 'https://$text';
    final uri = Uri.tryParse(withScheme);
    if (uri == null || uri.host.isEmpty) return null;
    if (uri.scheme != 'https' && uri.scheme != 'http') return null;
    return Uri(
      scheme: uri.scheme,
      host: uri.host,
      port: uri.hasPort ? uri.port : null,
    );
  }

  /// The stored form of what the user typed: the clean base address when it
  /// parses, and the trimmed text when it does not, so a half-typed address is
  /// never silently rewritten into something else.
  static String normalize(String raw) {
    final parsed = tryParse(raw);
    return parsed?.toString() ?? raw.trim();
  }
}
