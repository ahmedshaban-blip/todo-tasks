import 'package:flutter/foundation.dart';

@immutable
class CloudUser {
  const CloudUser({required this.id, required this.email, this.createdAt});

  final String id;
  final String email;
  final DateTime? createdAt;

  factory CloudUser.fromJson(Map<String, Object?> json) => CloudUser(
        id: (json['id'] as String?) ?? '',
        email: (json['email'] as String?) ?? '',
        createdAt: DateTime.tryParse((json['createdAt'] as String?) ?? ''),
      );

  Map<String, Object?> toJson() => <String, Object?>{
        'id': id,
        'email': email,
        'createdAt': createdAt?.toIso8601String(),
      };
}
