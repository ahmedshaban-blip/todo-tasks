import 'package:meta/meta.dart';

import 'package:todo_tasks/features/sync/domain/entities/cloud_user.dart';

@immutable
class CloudTokens {
  const CloudTokens({
    required this.accessToken,
    required this.refreshToken,
    required this.accessExpiresAt,
    this.refreshExpiresAt,
  });

  final String accessToken;
  final String refreshToken;
  final DateTime accessExpiresAt;
  final DateTime? refreshExpiresAt;

  /// True when the access token is gone or close enough that sending it would
  /// waste a request. A minute of slack covers a slow round trip.
  bool isStaleAt(DateTime now, {Duration skew = const Duration(seconds: 60)}) =>
      !now.isBefore(accessExpiresAt.subtract(skew));

  /// Reads the shape the API answers a sign-in with. `expiresIn` is seconds.
  factory CloudTokens.fromResponse(Map<String, Object?> json, DateTime now) {
    final access = json['accessToken'];
    final refresh = json['refreshToken'];
    if (access is! String || access.isEmpty) {
      throw const FormatException('The server did not send an access token.');
    }
    if (refresh is! String || refresh.isEmpty) {
      throw const FormatException('The server did not send a refresh token.');
    }
    final expiresIn = (json['expiresIn'] as num?)?.toInt() ?? 900;
    return CloudTokens(
      accessToken: access,
      refreshToken: refresh,
      accessExpiresAt: now.add(Duration(seconds: expiresIn)),
      refreshExpiresAt:
          DateTime.tryParse((json['refreshTokenExpiresAt'] as String?) ?? ''),
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
        'accessToken': accessToken,
        'refreshToken': refreshToken,
        'accessExpiresAt': accessExpiresAt.toUtc().toIso8601String(),
        'refreshExpiresAt': refreshExpiresAt?.toUtc().toIso8601String(),
      };

  factory CloudTokens.fromJson(Map<String, Object?> json) => CloudTokens(
        accessToken: (json['accessToken'] as String?) ?? '',
        refreshToken: (json['refreshToken'] as String?) ?? '',
        accessExpiresAt:
            DateTime.tryParse((json['accessExpiresAt'] as String?) ?? '') ??
                DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
        refreshExpiresAt:
            DateTime.tryParse((json['refreshExpiresAt'] as String?) ?? ''),
      );

  /// Never prints the tokens: this string can end up in a log or a crash
  /// report, and a token there is a token someone else can use.
  @override
  String toString() => 'CloudTokens(expires: $accessExpiresAt)';
}

/// What a successful sign-in, registration or refresh hands back.
@immutable

class AuthResult {
  const AuthResult({required this.user, required this.tokens});

  final CloudUser user;
  final CloudTokens tokens;
}

/// What the app keeps for a signed-in account. This is the whole payload of
/// the platform's secure storage entry.
@immutable

class StoredSession {
  const StoredSession({required this.user, required this.tokens});

  final CloudUser user;
  final CloudTokens tokens;

  Map<String, Object?> toJson() => <String, Object?>{
        'user': user.toJson(),
        'tokens': tokens.toJson(),
      };

  factory StoredSession.fromJson(Map<String, Object?> json) {
    final user = json['user'];
    final tokens = json['tokens'];
    if (user is! Map || tokens is! Map) {
      throw const FormatException('The saved sign-in is not readable.');
    }
    final parsed = StoredSession(
      user: CloudUser.fromJson(user.cast<String, Object?>()),
      tokens: CloudTokens.fromJson(tokens.cast<String, Object?>()),
    );
    if (parsed.user.id.isEmpty ||
        parsed.tokens.accessToken.isEmpty ||
        parsed.tokens.refreshToken.isEmpty) {
      throw const FormatException('The saved sign-in is incomplete.');
    }
    return parsed;
  }

  @override
  String toString() => 'StoredSession(${user.email})';
}
