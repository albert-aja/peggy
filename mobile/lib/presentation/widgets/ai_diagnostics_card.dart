import 'package:flutter/material.dart';
import 'package:peggy/domain/services/ai/ai_models.dart';
import 'package:peggy/domain/services/ai/gemini_ai_service.dart';
import 'package:peggy/presentation/screens/ai_chat_screen.dart';

class AiDiagnosticsCard extends StatefulWidget {
  final FinancialContext financialContext;

  const AiDiagnosticsCard({super.key, required this.financialContext});

  @override
  State<AiDiagnosticsCard> createState() => _AiDiagnosticsCardState();
}

class _AiDiagnosticsCardState extends State<AiDiagnosticsCard> {
  final GeminiAiService _aiService = GeminiAiService();
  AiDiagnosticsResult? _result;
  bool _isLoading = false;
  int _selectedTab = 0; // 0: Highlights, 1: Risks/Anomalies, 2: Advice

  @override
  void initState() {
    super.initState();
    _loadDiagnostic();
  }

  Future<void> _loadDiagnostic() async {
    setState(() => _isLoading = true);
    try {
      await _aiService.initialize();
      final res = await _aiService.generateDiagnostics(widget.financialContext);
      if (mounted) {
        setState(() => _result = res);
      }
    } catch (e) {
      debugPrint('Error generating diagnostics: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Color _getStatusColor(String label) {
    switch (label.toLowerCase()) {
      case 'optimal':
        return Colors.green;
      case 'balanced':
        return Colors.teal;
      case 'attention needed':
        return Colors.orange;
      case 'critical':
        return Colors.red;
      default:
        return Colors.deepPurple;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? [const Color(0xFF2C194D), const Color(0xFF1E1738)]
              : [const Color(0xFFF3E8FF), const Color(0xFFEBE4FF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDark ? Colors.purple.shade800 : Colors.purple.shade200,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.purple.withOpacity(0.08),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. Header Row
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.purple.shade400.withOpacity(0.2),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.auto_awesome, color: Colors.purple, size: 20),
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'AI Spending Diagnostic',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                if (_result != null)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: _getStatusColor(_result!.healthScoreLabel).withOpacity(0.15),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: _getStatusColor(_result!.healthScoreLabel)),
                    ),
                    child: Text(
                      _result!.healthScoreLabel,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: _getStatusColor(_result!.healthScoreLabel),
                      ),
                    ),
                  ),
                const SizedBox(width: 4),
                IconButton(
                  icon: _isLoading
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.refresh, size: 20),
                  tooltip: 'Refresh Diagnostic',
                  onPressed: _isLoading ? null : _loadDiagnostic,
                ),
              ],
            ),
            const SizedBox(height: 10),

            // 2. Executive Summary
            if (_result != null) ...[
              Text(
                _result!.summary,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.4,
                  color: isDark ? Colors.grey.shade300 : Colors.grey.shade800,
                ),
              ),
              const SizedBox(height: 14),

              // 3. Tab Chips (Highlights, Risks/Anomalies, Advice)
              Row(
                children: [
                  _buildTabChip(0, '✨ Highlights (${_result!.positiveHighlights.length})'),
                  const SizedBox(width: 6),
                  _buildTabChip(1, '⚠️ Anomalies (${_result!.anomalies.length + _result!.riskWarnings.length})'),
                  const SizedBox(width: 6),
                  _buildTabChip(2, '💡 Advice (${_result!.actionableAdvice.length})'),
                ],
              ),
              const SizedBox(height: 12),

              // 4. Tab Content
              _buildTabBody(isDark),

              const SizedBox(height: 14),

              // 5. Actions Row (Ask Copilot)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _result!.isFromCloudAi ? 'Powered by Gemini 2.0' : 'Smart Offline Engine',
                    style: TextStyle(fontSize: 10, fontStyle: FontStyle.italic, color: Colors.grey.shade500),
                  ),
                  TextButton.icon(
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.deepPurple,
                      visualDensity: VisualDensity.compact,
                    ),
                    icon: const Icon(Icons.chat_bubble_outline, size: 16),
                    label: const Text('Discuss with Copilot', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => AiChatScreen(
                            initialPrompt: 'Can you explain this diagnostic summary: "${_result!.summary}"?',
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ] else ...[
              const Center(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: CircularProgressIndicator(),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildTabChip(int index, String label) {
    final isSelected = _selectedTab == index;
    return InkWell(
      onTap: () => setState(() => _selectedTab = index),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: isSelected ? Colors.deepPurple : Colors.white.withOpacity(0.5),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? Colors.deepPurple : Colors.grey.shade300,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            color: isSelected ? Colors.white : Colors.black87,
          ),
        ),
      ),
    );
  }

  Widget _buildTabBody(bool isDark) {
    if (_result == null) return const SizedBox.shrink();

    if (_selectedTab == 0) {
      // Highlights
      if (_result!.positiveHighlights.isEmpty) {
        return const Text('No positive highlights recorded yet.', style: TextStyle(fontSize: 12, color: Colors.grey));
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: _result!.positiveHighlights
            .map((h) => Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.check_circle_outline, color: Colors.green, size: 16),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          h,
                          style: TextStyle(fontSize: 12.5, color: isDark ? Colors.grey.shade200 : Colors.black87),
                        ),
                      ),
                    ],
                  ),
                ))
            .toList(),
      );
    } else if (_selectedTab == 1) {
      // Anomalies & Risks
      final items = <Widget>[];

      for (final a in _result!.anomalies) {
        items.add(
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.warning_amber_rounded, color: Colors.amber, size: 16),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${a.category}: ${a.description}',
                    style: TextStyle(fontSize: 12.5, color: isDark ? Colors.grey.shade200 : Colors.black87),
                  ),
                ),
              ],
            ),
          ),
        );
      }

      for (final r in _result!.riskWarnings) {
        items.add(
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.error_outline, color: Colors.redAccent, size: 16),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    r,
                    style: TextStyle(fontSize: 12.5, color: isDark ? Colors.grey.shade200 : Colors.black87),
                  ),
                ),
              ],
            ),
          ),
        );
      }

      if (items.isEmpty) {
        return const Text('🎉 No anomalies or critical spending risks detected!', style: TextStyle(fontSize: 12, color: Colors.green));
      }
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: items);
    } else {
      // Advice
      if (_result!.actionableAdvice.isEmpty) {
        return const Text('Keep following your daily budgeting envelope.', style: TextStyle(fontSize: 12, color: Colors.grey));
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: _result!.actionableAdvice
            .map((adv) => Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.lightbulb_outline, color: Colors.deepPurple, size: 16),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          adv,
                          style: TextStyle(fontSize: 12.5, color: isDark ? Colors.grey.shade200 : Colors.black87),
                        ),
                      ),
                    ],
                  ),
                ))
            .toList(),
      );
    }
  }
}
