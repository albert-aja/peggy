import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:peggy/domain/aquascape/models/creature_model.dart';
import 'package:peggy/domain/aquascape/services/aquascape_storage.dart';
import 'package:peggy/domain/aquascape/services/creature_catalogue.dart';
import 'package:peggy/presentation/game/aquascape/renderers/creature_sprite_painter.dart';

class AquascapeShopSheet extends StatefulWidget {
  final VoidCallback onInhabitantsChanged;

  const AquascapeShopSheet({super.key, required this.onInhabitantsChanged});

  static void show(BuildContext context, {required VoidCallback onInhabitantsChanged}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => AquascapeShopSheet(onInhabitantsChanged: onInhabitantsChanged),
    );
  }

  @override
  State<AquascapeShopSheet> createState() => _AquascapeShopSheetState();
}

class _AquascapeShopSheetState extends State<AquascapeShopSheet> {
  int _selectedFilterIndex = 0;
  final List<String> _filters = [
    'All',
    'Common',
    'Character',
    'Majestic',
    'Deep Sea',
    'Mythical',
  ];

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AquascapeStorage(),
      builder: (context, _) {
        final storage = AquascapeStorage();
        final allItems = CreatureCatalogue.all;

        final filteredItems = allItems.where((c) {
          switch (_selectedFilterIndex) {
            case 1:
              return c.tier == CreatureTier.tier1Common;
            case 2:
              return c.tier == CreatureTier.tier2Character;
            case 3:
              return c.tier == CreatureTier.tier3Majestic;
            case 4:
              return c.tier == CreatureTier.deepSeaExotic;
            case 5:
              return c.tier == CreatureTier.specialMythical;
            default:
              return true;
          }
        }).toList();

        return Container(
          height: MediaQuery.of(context).size.height * 0.85,
          decoration: const BoxDecoration(
            color: Color(0xFF0D1622),
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(
            children: [
              // Drag bar
              Center(
                child: Container(
                  margin: const EdgeInsets.only(top: 12, bottom: 8),
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),

              // Wallet header
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                child: Row(
                  children: [
                    Text(
                      'Sanctuary Nursery & Shop',
                      style: GoogleFonts.inter(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const Spacer(),
                    // Pearls
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.cyanAccent.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.cyanAccent.withValues(alpha: 0.4)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.circle, color: Colors.cyanAccent, size: 12),
                          const SizedBox(width: 5),
                          Text(
                            '${storage.pearls} Pearls',
                            style: GoogleFonts.inter(
                              color: Colors.cyanAccent,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Coins
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.amberAccent.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.amberAccent.withValues(alpha: 0.4)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.monetization_on, color: Colors.amberAccent, size: 13),
                          const SizedBox(width: 5),
                          Text(
                            '${storage.coins}',
                            style: GoogleFonts.inter(
                              color: Colors.amberAccent,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Filter Tabs
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                child: Row(
                  children: List.generate(_filters.length, (idx) {
                    final selected = _selectedFilterIndex == idx;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(_filters[idx]),
                        selected: selected,
                        onSelected: (_) => setState(() => _selectedFilterIndex = idx),
                        selectedColor: Colors.tealAccent,
                        backgroundColor: const Color(0xFF162332),
                        labelStyle: GoogleFonts.inter(
                          color: selected ? Colors.black87 : Colors.white70,
                          fontWeight: selected ? FontWeight.bold : FontWeight.w500,
                          fontSize: 12,
                        ),
                      ),
                    );
                  }),
                ),
              ),

              const Divider(color: Colors.white12),

              // Collectibles Grid
              Expanded(
                child: GridView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    childAspectRatio: 0.76,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                  ),
                  itemCount: filteredItems.length,
                  itemBuilder: (context, idx) {
                    final item = filteredItems[idx];
                    final ownedQty = storage.getOwnedQuantity(item.id);
                    final isOwned = ownedQty > 0;

                    return Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFF131F2E),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isOwned
                              ? item.tierColor.withValues(alpha: 0.5)
                              : Colors.white12,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Miniature preview
                          Expanded(
                            child: Center(
                              child: item.imageAssetPath != null
                                  ? ClipRRect(
                                      borderRadius: BorderRadius.circular(10),
                                      child: Image.asset(
                                        item.imageAssetPath!,
                                        width: 80,
                                        height: 60,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, __, ___) => CustomPaint(
                                          size: const Size(80, 60),
                                          painter: _ShopItemMiniPainter(item: item),
                                        ),
                                      ),
                                    )
                                  : CustomPaint(
                                      size: const Size(80, 60),
                                      painter: _ShopItemMiniPainter(item: item),
                                    ),
                            ),
                          ),
                          const SizedBox(height: 6),

                          // Name & Tier
                          Text(
                            item.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.inter(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                          Text(
                            item.tierName,
                            style: GoogleFonts.inter(
                              color: item.tierColor,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 8),

                          // Adopt button
                          if (isOwned)
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(vertical: 6),
                              decoration: BoxDecoration(
                                color: Colors.tealAccent.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: Colors.tealAccent.withValues(alpha: 0.4)),
                              ),
                              child: Text(
                                'In Ocean ($ownedQty)',
                                textAlign: TextAlign.center,
                                style: GoogleFonts.inter(
                                  color: Colors.tealAccent,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 11,
                                ),
                              ),
                            )
                          else
                            Row(
                              children: [
                                Expanded(
                                  child: ElevatedButton(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.tealAccent,
                                      padding: EdgeInsets.zero,
                                      minimumSize: const Size(0, 32),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                    ),
                                    onPressed: () {
                                      final success = storage.purchaseWithPearls(item);
                                      if (success) {
                                        widget.onInhabitantsChanged();
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(
                                            backgroundColor: const Color(0xFF00695C),
                                            content: Text('${item.name} welcomed to the ocean!'),
                                          ),
                                        );
                                      } else {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          const SnackBar(
                                            content: Text('Need more pearls! Complete goals in Peggy to earn more.'),
                                          ),
                                        );
                                      }
                                    },
                                    child: Text(
                                      '${item.pearlCost} ?',
                                      style: GoogleFonts.inter(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.black87,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: OutlinedButton(
                                    style: OutlinedButton.styleFrom(
                                      padding: EdgeInsets.zero,
                                      minimumSize: const Size(0, 32),
                                      side: const BorderSide(color: Colors.amberAccent),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                    ),
                                    onPressed: () {
                                      final success = storage.purchaseWithCoins(item);
                                      if (success) {
                                        widget.onInhabitantsChanged();
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(
                                            backgroundColor: const Color(0xFF00695C),
                                            content: Text('${item.name} welcomed to the ocean!'),
                                          ),
                                        );
                                      } else {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          const SnackBar(
                                            content: Text('Need more coins! Record transactions in Peggy to earn.'),
                                          ),
                                        );
                                      }
                                    },
                                    child: Text(
                                      '${item.coinCost} ?',
                                      style: GoogleFonts.inter(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.amberAccent,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ShopItemMiniPainter extends CustomPainter {
  final AquascapeCreatureItem item;

  _ShopItemMiniPainter({required this.item});

  @override
  void paint(Canvas canvas, Size size) {
    CreatureSpritePainter.paintCreature(
      canvas: canvas,
      size: size,
      item: item,
      animTime: 1.0,
      isFacingLeft: false,
    );
  }

  @override
  bool shouldRepaint(covariant _ShopItemMiniPainter oldDelegate) => false;
}
