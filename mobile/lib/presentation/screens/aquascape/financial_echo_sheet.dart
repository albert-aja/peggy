import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:peggy/domain/aquascape/models/financial_echo_model.dart';

class FinancialEchoSheet extends StatelessWidget {
  final FinancialEchoState state;

  const FinancialEchoSheet({super.key, required this.state});

  static void show(BuildContext context, FinancialEchoState state) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => FinancialEchoSheet(state: state),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.82,
      decoration: const BoxDecoration(
        color: Color(0xFF0F1722),
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        children: [
          // Drag handle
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

          // Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Row(
              children: [
                const Icon(Icons.eco, color: Colors.tealAccent, size: 24),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Financial Sanctuary Echo',
                        style: GoogleFonts.inter(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      Text(
                        'How your ocean reflects your financial habits gently',
                        style: GoogleFonts.inter(fontSize: 12, color: Colors.white60),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.white54),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),

          const Divider(color: Colors.white12),

          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              children: [
                // Ecosystem Status Banner
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFF162536),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.tealAccent.withValues(alpha: 0.3)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        state.ecosystemHeadline,
                        style: GoogleFonts.inter(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.tealAccent,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        state.ecosystemSummary,
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          color: Colors.white70,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 18),

                Text(
                  'The 4 Continuous Environmental Zones',
                  style: GoogleFonts.inter(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 12),

                // 1. Surface Layer
                _buildLayerCard(
                  icon: Icons.waves,
                  iconColor: const Color(0xFF64B5F6),
                  zoneName: '1. Surface (Financial Flow)',
                  question: 'Is your money flowing sustainably?',
                  badgeText: state.flowState.name.toUpperCase(),
                  badgeColor: state.flowBadgeColor,
                  score: state.flowScore,
                  explanation: state.flowExplanation,
                ),

                const SizedBox(height: 12),

                // 2. Coral Reef
                _buildLayerCard(
                  icon: Icons.wb_sunny_outlined,
                  iconColor: const Color(0xFFE91E63),
                  zoneName: '2. Coral Reef (Financial Structure)',
                  question: 'Is your financial foundation stable?',
                  badgeText: state.structureState.name.toUpperCase(),
                  badgeColor: state.structureBadgeColor,
                  score: state.structureScore,
                  explanation: state.structureExplanation,
                ),

                const SizedBox(height: 12),

                // 3. Twilight
                _buildLayerCard(
                  icon: Icons.nightlight_round,
                  iconColor: const Color(0xFFAB47BC),
                  zoneName: '3. Twilight (Financial Patterns)',
                  question: 'Are spending patterns steady vs your baseline?',
                  badgeText: state.patternState.name.toUpperCase(),
                  badgeColor: Colors.purpleAccent,
                  score: state.patternScore,
                  explanation: state.patternExplanation,
                ),

                const SizedBox(height: 12),

                // 4. Deep Ocean
                _buildLayerCard(
                  icon: Icons.dark_mode_outlined,
                  iconColor: const Color(0xFF00E5FF),
                  zoneName: '4. Deep Ocean (Financial Resilience)',
                  question: 'How much safety buffer and breathing room exists?',
                  badgeText: state.resilienceState.name.toUpperCase(),
                  badgeColor: state.resilienceBadgeColor,
                  score: state.resilienceScore,
                  explanation: state.resilienceExplanation,
                ),

                const SizedBox(height: 20),

                // Friendly Non-Judgmental Note
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFF131F2D),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.white12),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.favorite, color: Colors.pinkAccent, size: 20),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Peggy Principle: Your ecosystem never deteriorates from inactivity or having a modest budget. Creatures never die. The ocean is designed to be a relaxing, judgment-free reflection of your journey.',
                          style: GoogleFonts.inter(
                            fontSize: 12.5,
                            color: Colors.white60,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLayerCard({
    required IconData icon,
    required Color iconColor,
    required String zoneName,
    required String question,
    required String badgeText,
    required Color badgeColor,
    required double score,
    required String explanation,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF141E2B),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: iconColor, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  zoneName,
                  style: GoogleFonts.inter(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: Colors.white,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: badgeColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: badgeColor.withValues(alpha: 0.5)),
                ),
                child: Text(
                  badgeText,
                  style: GoogleFonts.inter(
                    color: badgeColor,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            question,
            style: GoogleFonts.inter(
              fontSize: 12,
              color: Colors.white54,
              fontStyle: FontStyle.italic,
            ),
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: score,
              minHeight: 5,
              backgroundColor: Colors.white10,
              valueColor: AlwaysStoppedAnimation<Color>(badgeColor),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            explanation,
            style: GoogleFonts.inter(
              fontSize: 12.5,
              color: Colors.white70,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }
}
