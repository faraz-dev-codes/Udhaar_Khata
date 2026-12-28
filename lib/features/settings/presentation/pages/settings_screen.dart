import 'package:flutter/material.dart';

import 'package:udhaar_khata/features/auth/domain/entities/app_user.dart';

class SettingsScreen extends StatelessWidget {
  final AppUser user;

  const SettingsScreen({super.key, required this.user});

  Widget _detail(IconData icon, String title, String? value) {
    return ListTile(
      leading: Icon(icon),
      title: Text(title),
      subtitle: Text(
        value == null || value.isEmpty ? 'Not added' : value,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          _detail(Icons.person_outline, 'Owner name', user.ownerName),
          _detail(Icons.store_outlined, 'Shop name', user.shopName),
          _detail(Icons.email_outlined, 'Email', user.email),
          _detail(Icons.phone_outlined, 'Phone', user.phone),
        ],
      ),
    );
  }
}
