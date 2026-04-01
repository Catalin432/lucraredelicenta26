class UserProfile {
  final String? username;
  final String? firstName;
  final String? lastName;
  final String? email;
  final String? passwordHash;
  final bool isGuest;
  final DateTime? createdAt;

  const UserProfile({
    required this.username,
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.passwordHash,
    required this.isGuest,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'username': username,
      'firstName': firstName,
      'lastName': lastName,
      'email': email,
      'passwordHash': passwordHash,
      'isGuest': isGuest ? 1 : 0,
      'createdAt': createdAt?.toIso8601String(),
    };
  }

  factory UserProfile.fromMap(Map<String, dynamic> map) {
    return UserProfile(
      username: map['username'] as String?,
      firstName: map['firstName'] as String?,
      lastName: map['lastName'] as String?,
      email: map['email'] as String?,
      passwordHash: map['passwordHash'] as String?,
      isGuest: (map['isGuest'] as num?)?.toInt() == 1,
      createdAt: map['createdAt'] == null
          ? null
          : DateTime.tryParse(map['createdAt'] as String),
    );
  }
}
