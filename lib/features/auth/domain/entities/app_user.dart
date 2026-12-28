
class AppUser {
  final String uid;
  final String shopName;
  final String ownerName;
  final String email;
  final String? phone;
  final bool emailVerified;

  const AppUser({
    required this.uid,
    required this.shopName,
    required this.ownerName,
    required this.email,
    this.phone,
    required this.emailVerified,
  });
}
