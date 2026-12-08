/// The address of the Worker, and what counts as one.
///
/// The Worker's name is fixed in `cloudflare/wrangler.toml`, but the account
/// subdomain in front of it belongs to whoever deployed it, so the app cannot
/// know the whole address in advance. The field therefore ships with the shape
/// of a real address and the one part the user has to replace, instead of a
/// guess that would look real and fail at the first sign-in.
/// The address the app starts with, in one place: change this line when the
/// Worker is deployed. [CloudConfig.defaultWorkerUrl] is the same value, and
/// everything else reads it through there.
const String kDefaultWorkerUrl =
    'https://todo-tasks-api.YOUR-SUBDOMAIN.workers.dev';

class CloudConfig {
  const CloudConfig._();

  /// The part of [defaultWorkerUrl] the user replaces with their subdomain.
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
