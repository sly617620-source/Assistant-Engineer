import 'package:flutter/material.dart';

const logoAsset = 'assets/branding/assistant-engineer-logo.jpg';
const profileAsset = 'assets/branding/profile-default.jpg';

/// صورة المستخدم، وتعود للشعار عند عدم رفع صورة أو فشل تحميلها.
class UserAvatar extends StatelessWidget {
  const UserAvatar({super.key, this.url, this.size = 40});
  final String? url;
  final double size;

  @override
  Widget build(BuildContext context) {
    final fallback = Image.asset(profileAsset, width: size, height: size, fit: BoxFit.cover);
    return Semantics(
      label: 'الصورة الشخصية',
      image: true,
      child: ClipOval(
        child: url == null
            ? fallback
            : Image.network(url!, width: size, height: size, fit: BoxFit.cover, errorBuilder: (_, __, ___) => fallback),
      ),
    );
  }
}
