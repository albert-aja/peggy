import 'package:flutter/material.dart';
import 'package:peggy/domain/services/support_service.dart';

/// Modal bottom sheet simulating a 24/7 Voice Support Hotline with IVR phone tree,
/// interactive dialpad, live call timer, animated audio waveform, and real-time transcripts.
class VoiceSupportCallSheet extends StatefulWidget {
  final SupportService supportService;

  const VoiceSupportCallSheet({
    super.key,
    required this.supportService,
  });

  static Future<void> show(BuildContext context, SupportService service) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => VoiceSupportCallSheet(supportService: service),
    );
  }

  @override
  State<VoiceSupportCallSheet> createState() => _VoiceSupportCallSheetState();
}

class _VoiceSupportCallSheetState extends State<VoiceSupportCallSheet>
    with SingleTickerProviderStateMixin {
  bool _showDialpad = false;
  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);

    // Auto-start call when sheet opens if currently idle
    if (widget.supportService.callStatus == VoiceCallStatus.idle) {
      widget.supportService.startVoiceCall();
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return AnimatedBuilder(
      animation: widget.supportService,
      builder: (context, _) {
        final status = widget.supportService.callStatus;
        final isConnected = status == VoiceCallStatus.connected || status == VoiceCallStatus.onHold;

        return Container(
          height: MediaQuery.of(context).size.height * 0.88,
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E222D) : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.3),
                blurRadius: 20,
                offset: const Offset(0, -4),
              ),
            ],
          ),
          child: Column(
            children: [
              // Top drag handle
              const SizedBox(height: 12),
              Container(
                width: 44,
                height: 5,
                decoration: BoxDecoration(
                  color: Colors.grey.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              const SizedBox(height: 16),

              // Header: Hotline Info
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.teal.withValues(alpha: 0.15),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.phone_in_talk, color: Colors.teal, size: 22),
                        ),
                        const SizedBox(width: 12),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Peggy 24/7 Hotline',
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                            ),
                            Text(
                              '1500-73449 (Toll-Free Priority)',
                              style: TextStyle(
                                fontSize: 12,
                                color: isDark ? Colors.grey[400] : Colors.grey[600],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () {
                        if (status != VoiceCallStatus.idle) {
                          widget.supportService.endVoiceCall();
                        }
                        Navigator.pop(context);
                      },
                    ),
                  ],
                ),
              ),
              const Divider(height: 24),

              // Call Status Banner & Timer
              _buildCallStatusBadge(status),
              const SizedBox(height: 8),

              // Animated Waveform Display (when connected)
              if (isConnected) _buildWaveformVisualizer(),

              const SizedBox(height: 12),

              // Center content: IVR Transcript & Prompts
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: _showDialpad
                      ? _buildDialpadView()
                      : _buildTranscriptAndPromptView(isDark),
                ),
              ),

              // Bottom Call Action Controls
              _buildCallControls(isConnected),
              const SizedBox(height: 24),
            ],
          ),
        );
      },
    );
  }

  Widget _buildCallStatusBadge(VoiceCallStatus status) {
    String label = '';
    Color color = Colors.grey;

    switch (status) {
      case VoiceCallStatus.idle:
        label = 'Call Ended';
        color = Colors.grey;
        break;
      case VoiceCallStatus.dialing:
        label = 'Dialing...';
        color = Colors.amber.shade700;
        break;
      case VoiceCallStatus.ringing:
        label = 'Ringing...';
        color = Colors.blue;
        break;
      case VoiceCallStatus.connected:
        label = widget.supportService.formattedCallDuration;
        color = Colors.green;
        break;
      case VoiceCallStatus.onHold:
        label = 'On Hold (${widget.supportService.formattedCallDuration})';
        color = Colors.orange;
        break;
      case VoiceCallStatus.ended:
        label = 'Call Disconnected';
        color = Colors.red;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 8),
          Text(
            label,
            style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 13),
          ),
        ],
      ),
    );
  }

  Widget _buildWaveformVisualizer() {
    final level = widget.supportService.waveformLevel;
    return SizedBox(
      height: 36,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(16, (index) {
          final factor = (index % 4 + 1) / 4.0;
          final barHeight = 8.0 + (level * 24.0 * factor);
          return AnimatedContainer(
            duration: const Duration(milliseconds: 120),
            width: 4,
            height: barHeight,
            margin: const EdgeInsets.symmetric(horizontal: 2.5),
            decoration: BoxDecoration(
              color: Colors.teal.withValues(alpha: 0.6 + (factor * 0.4)),
              borderRadius: BorderRadius.circular(2),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildTranscriptAndPromptView(bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Current IVR Prompt Box
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF282E3E) : const Color(0xFFF0F5F9),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isDark ? Colors.white12 : Colors.blue.withValues(alpha: 0.2),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.record_voice_over, color: Colors.blue, size: 18),
                  const SizedBox(width: 8),
                  Text(
                    'Interactive IVR Guidance',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Colors.blue.shade700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                widget.supportService.currentIvrPrompt,
                style: const TextStyle(fontSize: 13, height: 1.4),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Live Call Transcript Header
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Real-Time Call Transcript',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.grey[400] : Colors.grey[600],
              ),
            ),
            const Icon(Icons.subtitles, size: 16, color: Colors.grey),
          ],
        ),
        const SizedBox(height: 8),

        // Transcript Items
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF141720) : Colors.grey.shade50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.withValues(alpha: 0.2)),
            ),
            child: widget.supportService.callTranscripts.isEmpty
                ? const Center(
                    child: Text('Connecting to Peggy hotline...', style: TextStyle(color: Colors.grey, fontSize: 12)),
                  )
                : ListView.builder(
                    itemCount: widget.supportService.callTranscripts.length,
                    itemBuilder: (context, idx) {
                      final line = widget.supportService.callTranscripts[idx];
                      final isBot = line.startsWith('[IVR Bot]') || line.startsWith('[Officer');
                      final isUser = line.startsWith('[User Dialpad]');

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Text(
                          line,
                          style: TextStyle(
                            fontSize: 12,
                            height: 1.3,
                            color: isBot
                                ? Colors.teal
                                : isUser
                                    ? Colors.blue
                                    : (isDark ? Colors.grey[300] : Colors.black87),
                            fontWeight: (isBot || isUser) ? FontWeight.w600 : FontWeight.normal,
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ),
      ],
    );
  }

  Widget _buildDialpadView() {
    final keys = [
      ['1', '2', '3'],
      ['4', '5', '6'],
      ['7', '8', '9'],
      ['*', '0', '#'],
    ];

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Text(
          'Keypad Tone Simulator',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
        ),
        const SizedBox(height: 12),
        ...keys.map((row) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: row.map((key) {
                return InkWell(
                  onTap: () {
                    widget.supportService.pressKeypad(key);
                  },
                  borderRadius: BorderRadius.circular(35),
                  child: Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Theme.of(context).primaryColor.withValues(alpha: 0.1),
                      border: Border.all(
                        color: Theme.of(context).primaryColor.withValues(alpha: 0.3),
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      key,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildCallControls(bool isConnected) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          // Mute Button
          IconButton(
            iconSize: 28,
            style: IconButton.styleFrom(
              backgroundColor: widget.supportService.isMuted
                  ? Colors.red.withValues(alpha: 0.15)
                  : Colors.grey.withValues(alpha: 0.15),
            ),
            icon: Icon(
              widget.supportService.isMuted ? Icons.mic_off : Icons.mic,
              color: widget.supportService.isMuted ? Colors.red : Colors.grey[700],
            ),
            onPressed: isConnected ? () => widget.supportService.toggleMute() : null,
          ),

          // Keypad Toggle Button
          IconButton(
            iconSize: 28,
            style: IconButton.styleFrom(
              backgroundColor: _showDialpad
                  ? Colors.teal.withValues(alpha: 0.2)
                  : Colors.grey.withValues(alpha: 0.15),
            ),
            icon: Icon(
              Icons.dialpad,
              color: _showDialpad ? Colors.teal : Colors.grey[700],
            ),
            onPressed: isConnected
                ? () {
                    setState(() {
                      _showDialpad = !_showDialpad;
                    });
                  }
                : null,
          ),

          // Speaker Button
          IconButton(
            iconSize: 28,
            style: IconButton.styleFrom(
              backgroundColor: widget.supportService.isSpeakerOn
                  ? Colors.blue.withValues(alpha: 0.15)
                  : Colors.grey.withValues(alpha: 0.15),
            ),
            icon: Icon(
              widget.supportService.isSpeakerOn ? Icons.volume_up : Icons.volume_off,
              color: widget.supportService.isSpeakerOn ? Colors.blue : Colors.grey[700],
            ),
            onPressed: isConnected ? () => widget.supportService.toggleSpeaker() : null,
          ),

          // End Call Button
          IconButton(
            iconSize: 32,
            style: IconButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            icon: const Icon(Icons.call_end),
            onPressed: () {
              widget.supportService.endVoiceCall();
              Navigator.pop(context);
            },
          ),
        ],
      ),
    );
  }
}
