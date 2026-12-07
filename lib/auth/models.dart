// Model data Autentikasi & Ringkasan Pengguna dari endpoint DRF /api/auth/...
// Selaras dengan UserSummarySerializer di sayangin/main/serializers.py.

class AuthUser {
  final int id;
  final String username;
  final String email;
  final String firstName;
  final String fullName;
  final String phoneNumber;
  final String role; // "PERSONAL" | "LEMBAGA"
  final bool googleConnected;
  final String googleEmail;
  final bool hasUsablePassword;
  final bool onboardingComplete;

  const AuthUser({
    required this.id,
    required this.username,
    required this.email,
    required this.firstName,
    required this.fullName,
    required this.phoneNumber,
    required this.role,
    required this.googleConnected,
    required this.googleEmail,
    required this.hasUsablePassword,
    required this.onboardingComplete,
  });

  bool get isLembaga => role.toUpperCase() == 'LEMBAGA';

  bool get isPersonal => !isLembaga;

  String get displayName {
    if (fullName.trim().isNotEmpty) return fullName.trim();
    if (firstName.trim().isNotEmpty) return firstName.trim();
    return username;
  }

  String get roleLabel => isLembaga ? 'Lembaga Mitra' : 'Personal';

  String get initials {
    final parts = displayName
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'S';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
  }

  AuthUser copyWith({
    String? email,
    String? firstName,
    String? fullName,
    String? phoneNumber,
    bool? hasUsablePassword,
    bool? onboardingComplete,
  }) =>
      AuthUser(
        id: id,
        username: username,
        email: email ?? this.email,
        firstName: firstName ?? this.firstName,
        fullName: fullName ?? this.fullName,
        phoneNumber: phoneNumber ?? this.phoneNumber,
        role: role,
        googleConnected: googleConnected,
        googleEmail: googleEmail,
        hasUsablePassword: hasUsablePassword ?? this.hasUsablePassword,
        onboardingComplete: onboardingComplete ?? this.onboardingComplete,
      );

  factory AuthUser.fromJson(Map<String, dynamic> json) => AuthUser(
    id: (json['id'] as num?)?.toInt() ?? 0,
    username: (json['username'] ?? '').toString(),
    email: (json['email'] ?? '').toString(),
    firstName: (json['first_name'] ?? '').toString(),
    fullName: (json['full_name'] ?? '').toString(),
    phoneNumber: (json['phone_number'] ?? '').toString(),
    role: (json['role'] ?? 'PERSONAL').toString().toUpperCase(),
    googleConnected: json['google_connected'] == true,
    googleEmail: (json['google_email'] ?? '').toString(),
    hasUsablePassword: json['has_usable_password'] != false,
    onboardingComplete: json['onboarding_complete'] == true,
  );
}

class AuthResult {
  final String message;
  final AuthUser user;
  final String nextStep;

  const AuthResult({
    required this.message,
    required this.user,
    required this.nextStep,
  });

  factory AuthResult.fromJson(Map<String, dynamic> json) => AuthResult(
    message: (json['message'] ?? '').toString(),
    user: AuthUser.fromJson(Map<String, dynamic>.from(json['user'] as Map)),
    nextStep: (json['next_step'] ?? 'show_main').toString(),
  );
}
