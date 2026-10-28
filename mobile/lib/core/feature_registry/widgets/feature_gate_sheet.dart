import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:peggy/core/feature_registry/feature_module.dart';
import 'package:peggy/core/feature_registry/feature_registry.dart';
import 'package:peggy/presentation/screens/feature_center_screen.dart';

class FeatureGateSheet extends StatelessWidget {
  final FeatureModule module;
  final VoidCallback? onActivated;

  const FeatureGateSheet({
    super.key,
    required this.module,
    this.onActivated,
  });

  static Future<bool> show(
    BuildContext context, {
    required FeatureModule module,
    VoidCallback? onActivated,
  }) async {
    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => FeatureGateSheet(
        module: module,
        onActivated: onActivated,
      ),
    );
    return result ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final meta = module.metadata;
    final isAvailable = FeatureRegistry().isModuleAvailable(meta.id);

    return Container(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.25),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Drag handle
          Container(
            width: 44,
            height: 5,
            decoration: BoxDecoration(
              color: isDark ? Colors.white24 : Colors.grey.shade300,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
          const SizedBox(height: 24),

          // Icon container
          Container(
            width: 68,
            height: 68,
            decoration: BoxDecoration(
              color: isAvailable
                  ? Colors.teal.withValues(alpha: 0.15)
                  : Colors.amber.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(
              meta.icon,
              size: 34,
              color: isAvailable ? Colors.teal : Colors.amber.shade800,
            ),
          ),
          const SizedBox(height: 16),

          // Title
          Text(
            meta.name,
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: isDark ? Colors.white : const Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 8),

          // Status Badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: isAvailable
                  ? Colors.blue.withValues(alpha: 0.15)
                  : Colors.red.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              isAvailable ? 'OPTIONAL FEATURE PACK' : 'CURRENTLY UNAVAILABLE',
              style: GoogleFonts.inter(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: isAvailable ? Colors.blueAccent : Colors.redAccent,
                letterSpacing: 0.5,
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Description
          Text(
            isAvailable
                ? 'This feature pack is currently turned off to keep your money management lightweight. You can enable it anytime.'
                : 'This feature is currently restricted by administrative policy or incompatible with your client version.',
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              fontSize: 14,
              color: isDark ? Colors.white70 : Colors.grey.shade600,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 16),

          // Metadata pills
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildMetaPill(
                icon: Icons.storage_rounded,
                text: '~${meta.estimatedSizeMb} MB',
                isDark: isDark,
              ),
              const SizedBox(width: 12),
              _buildMetaPill(
                icon: meta.requiresNetwork ? Icons.wifi : Icons.offline_pin,
                text: meta.requiresNetwork ? 'Online' : 'Offline Ready',
                isDark: isDark,
              ),
            ],
          ),
          const SizedBox(height: 28),

          // Action Buttons
          if (isAvailable) ...[
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0F766E),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  elevation: 0,
                ),
                icon: const Icon(Icons.bolt_rounded),
                label: Text(
                  'Enable Pack Now',
                  style: GoogleFonts.inter(
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                  ),
                ),
                onPressed: () async {
                  final success =
                      await FeatureRegistry().setModuleEnabled(meta.id, true);
                  if (context.mounted) {
                    Navigator.pop(context, success);
                    if (success && onActivated != null) {
                      onActivated!();
                    }
                  }
                },
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              height: 46,
              child: TextButton(
                onPressed: () {
                  Navigator.pop(context, false);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const FeatureCenterScreen()),
                  );
                },
                child: Text(
                  'Manage in Feature Center',
                  style: GoogleFonts.inter(
                    color: isDark ? Colors.white70 : Colors.grey.shade700,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
          ] else ...[
            SizedBox(
              width: double.infinity,
              height: 48,
              child: OutlinedButton(
                onPressed: () => Navigator.pop(context, false),
                style: OutlinedButton.styleFrom(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text('Close'),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMetaPill({
    required IconData icon,
    required String text,
    required bool isDark,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: 0.05)
            : Colors.grey.shade100,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.08)
              : Colors.grey.shade200,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: isDark ? Colors.white60 : Colors.grey.shade600),
          const SizedBox(width: 6),
          Text(
            text,
            style: GoogleFonts.inter(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: isDark ? Colors.white70 : Colors.grey.shade700,
            ),
          ),
        ],
      ),
    );
  }
}
