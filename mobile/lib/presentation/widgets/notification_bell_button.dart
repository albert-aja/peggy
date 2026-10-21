import 'package:flutter/material.dart';
import 'package:peggy/core/constants/app_theme.dart';
import 'package:peggy/presentation/providers/notification_provider.dart';
import 'package:peggy/presentation/screens/notification_screen.dart';
import 'package:provider/provider.dart';

/// Reusable AppBar action button displaying a notification bell with a dynamic unread counter badge.
class NotificationBellButton extends StatelessWidget {
  final Color? iconColor;

  const NotificationBellButton({
    super.key,
    this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return Consumer<NotificationProvider>(
      builder: (context, provider, child) {
        final count = provider.unreadCount;
        final countText = count > 99 ? '99+' : '$count';

        return Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            IconButton(
              tooltip: 'Notifications',
              icon: Icon(
                count > 0 ? Icons.notifications : Icons.notifications_none_outlined,
                color: iconColor ?? AppColors.white,
                size: 24,
              ),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const NotificationScreen(),
                  ),
                );
              },
            ),
            if (count > 0)
              Positioned(
                top: 8,
                right: 8,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.accent,
                    borderRadius: BorderRadius.circular(10),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.25),
                        blurRadius: 4,
                        offset: const Offset(0, 1),
                      ),
                    ],
                  ),
                  constraints: const BoxConstraints(
                    minWidth: 16,
                    minHeight: 16,
                  ),
                  child: Text(
                    countText,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: AppColors.darkBg,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      height: 1.0,
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
