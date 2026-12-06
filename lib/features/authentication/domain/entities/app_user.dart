class AppUser {
  final String id;
  final String fullName;
  final String role;
  final bool isActive;

  const AppUser({
    required this.id,
    required this.fullName,
    required this.role,
    required this.isActive,
  });

  bool get isOwner => role == 'OWNER';

  bool get isAdmin => role == 'ADMIN';
}