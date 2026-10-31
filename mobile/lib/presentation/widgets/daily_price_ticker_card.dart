import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:peggy/core/constants/app_theme.dart';
import 'package:peggy/data/models/commodity_price_item.dart';
import 'package:peggy/data/models/feature_flag_config.dart';
import 'package:peggy/domain/services/commodity_price_service.dart';
import 'package:peggy/domain/services/feature_flag_service.dart';
import 'package:peggy/presentation/screens/daily_item_price_screen.dart';

class DailyPriceTickerCard extends StatefulWidget {
  const DailyPriceTickerCard({super.key});

  @override
  State<DailyPriceTickerCard> createState() => _DailyPriceTickerCardState();
}

class _DailyPriceTickerCardState extends State<DailyPriceTickerCard> {
  final CommodityPriceService _service = CommodityPriceService();
  List<CommodityPriceItem> _items = [];
  bool _isLoading = true;
  String _countryCode = 'ID';
  String _regionName = 'DKI Jakarta';

  @override
  void initState() {
    super.initState();
    _loadTickerData();
  }

  Future<void> _loadTickerData() async {
    _countryCode = await _service.getSelectedCountry();
    _regionName = await _service.getSelectedRegion();

    final items = await _service.getItems(
      countryCode: _countryCode,
      regionName: _regionName,
    );

    if (mounted) {
      setState(() {
        _items = items.take(3).toList();
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!FeatureFlagService().isFeatureEnabled(FeatureFlagKeys.liveCryptoTickers)) {
      return const SizedBox.shrink();
    }
    if (_isLoading) return const SizedBox.shrink();
    if (_items.isEmpty) return const SizedBox.shrink();

    final country = CommodityCountry.findByCode(_countryCode);

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 6, 16, 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.cardBorder),
        boxShadow: const [
          BoxShadow(
            color: Color(0x08000000),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row
          InkWell(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => DailyItemPriceScreen(
                    initialCountryCode: _countryCode,
                    initialRegion: _regionName,
                  ),
                ),
              ).then((_) => _loadTickerData());
            },
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEFF6FF),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.local_gas_station_rounded, color: AppColors.primaryBlue, size: 18),
                    ),
                    const SizedBox(width: 8),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              'Daily Price Ticker',
                              style: GoogleFonts.inter(
                                color: AppColors.primaryNavy,
                                fontSize: 13.5,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Text(country.flag, style: const TextStyle(fontSize: 12)),
                          ],
                        ),
                        Text(
                          '$_regionName • BBM & Sembako',
                          style: GoogleFonts.inter(color: const Color(0xFF64748B), fontSize: 10.5),
                        ),
                      ],
                    ),
                  ],
                ),
                Row(
                  children: [
                    Text(
                      'View All',
                      style: GoogleFonts.inter(
                        color: AppColors.primaryBlue,
                        fontSize: 11.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Icon(Icons.chevron_right_rounded, color: AppColors.primaryBlue, size: 16),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Ticker Items
          Row(
            children: _items.map((item) {
              return Expanded(
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 8),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceSoft,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.cardBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(color: const Color(0xFF475569), fontSize: 11, fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        item.formattedPrice,
                        style: GoogleFonts.inter(
                          color: const Color(0xFF0F172A),
                          fontSize: 12.5,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          Icon(item.trendIcon, color: item.trendColor, size: 12),
                          const SizedBox(width: 2),
                          Text(
                            item.changeFormatted,
                            style: GoogleFonts.inter(
                              color: item.trendColor,
                              fontSize: 9.5,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}
