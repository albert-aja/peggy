import 'dart:async';
import 'package:flutter/material.dart';
import 'package:peggy/data/models/realtime_models.dart';
import 'package:peggy/domain/services/realtime_service.dart';

/// Floating in-app toast notification banner that displays real-time push alerts.
class RealtimeToastOverlay extends StatefulWidget {
  final RealtimeService? service;
  final Widget child;

  const RealtimeToastOverlay({
    super.key,
    this.service,
    required this.child,
  });

  @override
  State<RealtimeToastOverlay> createState() => _RealtimeToastOverlayState();
}

class _RealtimeToastOverlayState extends State<RealtimeToastOverlay>
    with SingleTickerProviderStateMixin {
  late final RealtimeService _service;
  late AnimationController _animController;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _fadeAnimation;

  RealtimeNotificationEvent? _activeEvent;
  Timer? _dismissTimer;

  @override
  void initState() {
    super.initState();
    _service = widget.service ?? RealtimeService();

    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0.0, -1.2),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOutCubic,
    ));

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeIn),
    );

    _service.latestToastEvent.addListener(_onToastEventChanged);
  }

  @override
  void dispose() {
    _service.latestToastEvent.removeListener(_onToastEventChanged);
    _dismissTimer?.cancel();
    _animController.dispose();
    super.dispose();
  }

  void _onToastEventChanged() {
    final event = _service.latestToastEvent.value;
    if (event == null) {
      if (_animController.isCompleted || _animController.isAnimating) {
        _animController.reverse().then((_) {
          if (mounted) setState(() => _activeEvent = null);
        });
      }
      return;
    }

    _dismissTimer?.cancel();
    setState(() => _activeEvent = event);
    _animController.forward(from: 0.0);

    // Auto-dismiss after 4.5 seconds
    _dismissTimer = Timer(const Duration(milliseconds: 4500), () {
      if (mounted) {
        _animController.reverse().then((_) {
          if (mounted) {
            _service.dismissToast();
            setState(() => _activeEvent = null);
          }
        });
      }
    });
  }

  Color _getEventColor(RealtimeNotificationEvent event) {
    switch (event.category) {
      case 'TRANSACTION':
        return const Color(0xFF10B981); // Emerald
      case 'BUDGET':
        return const Color(0xFFF59E0B); // Amber
      case 'GOAL':
        return const Color(0xFF3B82F6); // Blue
      case 'SECURITY':
        return const Color(0xFFEF4444); // Crimson
      case 'COLLAB':
        return const Color(0xFF8B5CF6); // Purple
      default:
        return const Color(0xFF2563EB);
    }
  }

  IconData _getEventIcon(RealtimeNotificationEvent event) {
    switch (event.category) {
      case 'TRANSACTION':
        return Icons.account_balance_wallet_rounded;
      case 'BUDGET':
        return Icons.pie_chart_outline_rounded;
      case 'GOAL':
        return Icons.flag_circle_rounded;
      case 'SECURITY':
        return Icons.shield_rounded;
      case 'COLLAB':
        return Icons.group_rounded;
      default:
        return Icons.notifications_active_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        widget.child,
        if (_activeEvent != null)
          Positioned(
            top: MediaQuery.of(context).padding.top + 8,
            left: 16,
            right: 16,
            child: Material(
              type: MaterialType.transparency,
              child: SlideTransition(
                position: _slideAnimation,
                child: FadeTransition(
                  opacity: _fadeAnimation,
                  child: _buildToastCard(_activeEvent!),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildToastCard(RealtimeNotificationEvent event) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accentColor = _getEventColor(event);

    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: accentColor.withValues(alpha: 0.4), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: accentColor.withValues(alpha: 0.18),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      color: accentColor.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(_getEventIcon(event), color: accentColor, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: accentColor.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                event.category,
                                style: TextStyle(
                                  color: accentColor,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 0.4,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            const Text('•', style: TextStyle(color: Colors.grey, fontSize: 10)),
                            const SizedBox(width: 6),
                            const Text(
                              'Just now',
                              style: TextStyle(color: Colors.grey, fontSize: 11),
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          event.title,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: isDark ? Colors.white : Colors.black87,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          event.content,
                          style: TextStyle(
                            fontSize: 12,
                            color: isDark ? Colors.grey[300] : Colors.grey[700],
                            height: 1.3,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, size: 18),
                    color: Colors.grey,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    onPressed: () {
                      _dismissTimer?.cancel();
                      _animController.reverse().then((_) {
                        if (mounted) {
                          _service.dismissToast();
                          setState(() => _activeEvent = null);
                        }
                      });
                    },
                  ),
                ],
              ),
            ),
            // Bottom glowing accent line
            Container(
              height: 2.5,
              width: double.infinity,
              color: accentColor.withValues(alpha: 0.8),
            ),
          ],
        ),
      ),
    );
  }
}
