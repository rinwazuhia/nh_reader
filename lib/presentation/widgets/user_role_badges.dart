import 'package:flutter/material.dart';

class UserRoleBadges extends StatelessWidget {
  final bool isSuperuser;
  final bool isStaff;
  final List<String> roles;
  final bool compact;

  const UserRoleBadges({
    super.key,
    this.isSuperuser = false,
    this.isStaff = false,
    this.roles = const [],
    this.compact = false,
  });

  static String formatRoleLabel(String role) {
    final parts = role
        .trim()
        .replaceAll(RegExp(r'[_-]+'), ' ')
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty);
    return parts
        .map((p) => p[0].toUpperCase() + p.substring(1).toLowerCase())
        .join(' ');
  }

  @override
  Widget build(BuildContext context) {
    final badges = <Widget>[];
    final shown = <String>{};

    if (isSuperuser) {
      shown.add('superuser');
      badges.add(
        _RoleBadge(
          key: const Key('role_badge_superuser'),
          label: 'SUPERUSER',
          icon: Icons.verified_user_outlined,
          color: Colors.amberAccent,
          compact: compact,
        ),
      );
    }

    if (isStaff) {
      shown.add('staff');
      badges.add(
        _RoleBadge(
          key: const Key('role_badge_staff'),
          label: 'STAFF',
          icon: Icons.shield_outlined,
          color: Colors.lightBlueAccent,
          compact: compact,
        ),
      );
    }

    for (final rawRole in roles) {
      final trimmed = rawRole.trim();
      if (trimmed.isEmpty) continue;
      final normalized = trimmed.toLowerCase();
      if (shown.contains(normalized)) continue;
      shown.add(normalized);

      final isMod = normalized.contains('mod');
      badges.add(
        _RoleBadge(
          key: ValueKey('role_badge_$normalized'),
          label: formatRoleLabel(trimmed),
          icon: isMod ? Icons.gavel_outlined : Icons.workspace_premium_outlined,
          color: isMod ? Colors.tealAccent : Colors.purpleAccent,
          compact: compact,
        ),
      );
    }

    if (badges.isEmpty) return const SizedBox.shrink();

    return Wrap(
      spacing: compact ? 4 : 6,
      runSpacing: compact ? 3 : 4,
      children: badges,
    );
  }
}

class _RoleBadge extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final bool compact;

  const _RoleBadge({
    super.key,
    required this.label,
    required this.icon,
    required this.color,
    required this.compact,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 5 : 7,
        vertical: compact ? 1.5 : 3,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(compact ? 5 : 6),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: compact ? 10 : 12, color: color),
          SizedBox(width: compact ? 3 : 4),
          Text(
            label,
            style: TextStyle(
              fontSize: compact ? 9.5 : 10.5,
              fontWeight: FontWeight.w700,
              color: color,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }
}
