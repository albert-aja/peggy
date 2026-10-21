import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:peggy/domain/aquascape/models/creature_model.dart';
import 'package:peggy/domain/aquascape/services/aquascape_storage.dart';
import 'package:peggy/presentation/game/aquascape/renderers/creature_sprite_painter.dart';

class CreatureInspectorSheet extends StatefulWidget {
  final AquascapeCreatureItem item;
  final VoidCallback onFeed;

  const CreatureInspectorSheet({
    super.key,
    required this.item,
    required this.onFeed,
  });

  static void show(
    BuildContext context,
    AquascapeCreatureItem item, {
    required VoidCallback onFeed,
  }) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => CreatureInspectorSheet(
        item: item,
        onFeed: onFeed,
      ),
    );
  }

  @override
  State<CreatureInspectorSheet> createState() => _CreatureInspectorSheetState();
}

class _CreatureInspectorSheetState extends State<CreatureInspectorSheet>
    with SingleTickerProviderStateMixin {
  late AnimationController _anim;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AquascapeStorage(),
      builder: (context, _) {
        final storage = AquascapeStorage();
        final currentItem = storage.ownedCreatures.firstWhere(
          (c) => c.id == widget.item.id,
          orElse: () => widget.item,
        );

        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          decoration: const BoxDecoration(
            color: Color(0xFF101924),
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Drag Indicator
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 16),

              // Creature Preview
              SizedBox(
                height: 120,
                width: 140,
                child: currentItem.imageAssetPath != null
                    ? Center(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: Image.asset(
                            currentItem.imageAssetPath!,
                            fit: BoxFit.contain,
                          ),
                        ),
                      )
                    : AnimatedBuilder(
                        animation: _anim,
                        builder: (context, _) {
                          return CustomPaint(
                            painter: _SingleCreaturePreviewPainter(
                              item: currentItem,
                              animTime: _anim.value * 6.28,
                            ),
                          );
                        },
                      ),
              ),

              const SizedBox(height: 12),

              // Creature Name & Species
              Text(
                currentItem.name,
                style: GoogleFonts.inter(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              Text(
                currentItem.scientificName,
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontStyle: FontStyle.italic,
                  color: Colors.white54,
                ),
              ),

              const SizedBox(height: 12),

              // Badges
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: currentItem.tierColor.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: currentItem.tierColor.withValues(alpha: 0.5)),
                    ),
                    child: Text(
                      currentItem.tierName,
                      style: GoogleFonts.inter(
                        color: currentItem.tierColor,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.blueGrey.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.white24),
                    ),
                    child: Text(
                      currentItem.preferredLayer.name.toUpperCase(),
                      style: GoogleFonts.inter(
                        color: Colors.white70,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 14),

              // Happiness Bar
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFF162332),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.favorite, color: Colors.pinkAccent, size: 20),
                    const SizedBox(width: 10),
                    Text(
                      'Comfort: ${currentItem.happiness}%',
                      style: GoogleFonts.inter(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: currentItem.happiness / 100.0,
                          minHeight: 6,
                          backgroundColor: Colors.white12,
                          valueColor: const AlwaysStoppedAnimation<Color>(Colors.pinkAccent),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 12),

              // Biology / Description Note
              Text(
                currentItem.description,
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(
                  fontSize: 13,
                  color: Colors.white70,
                  height: 1.4,
                ),
              ),

              const SizedBox(height: 20),

              // Feed Button
              ElevatedButton.icon(
                onPressed: () {
                  storage.feedCreature(currentItem.id);
                  widget.onFeed();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      duration: const Duration(milliseconds: 1400),
                      backgroundColor: const Color(0xFF00695C),
                      content: Row(
                        children: [
                          const Icon(Icons.favorite, color: Colors.pinkAccent, size: 18),
                          const SizedBox(width: 8),
                          Text('${currentItem.name} enjoyed a nutritious snack! (+8% Comfort)'),
                        ],
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.bubble_chart, color: Colors.black87),
                label: Text(
                  'Feed Delicious Treat',
                  style: GoogleFonts.inter(
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                    fontSize: 14,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.tealAccent,
                  minimumSize: const Size.fromHeight(46),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
              const SizedBox(height: 10),
            ],
          ),
        );
      },
    );
  }
}

class _SingleCreaturePreviewPainter extends CustomPainter {
  final AquascapeCreatureItem item;
  final double animTime;

  _SingleCreaturePreviewPainter({required this.item, required this.animTime});

  @override
  void paint(Canvas canvas, Size size) {
    CreatureSpritePainter.paintCreature(
      canvas: canvas,
      size: size,
      item: item,
      animTime: animTime,
      isFacingLeft: false,
    );
  }

  @override
  bool shouldRepaint(covariant _SingleCreaturePreviewPainter oldDelegate) => true;
}
