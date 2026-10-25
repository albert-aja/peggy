import 'package:flutter/material.dart';
import 'package:peggy/data/models/realtime_models.dart';
import 'package:peggy/domain/services/realtime_service.dart';

/// Live Collaborator Presence bar showing active collaborators and typing indicators in real-time.
class CollaboratorPresenceBar extends StatelessWidget {
  final String pocketId;
  final RealtimeService? service;
  final VoidCallback? onPlaygroundTap;

  const CollaboratorPresenceBar({
    super.key,
    required this.pocketId,
    this.service,
    this.onPlaygroundTap,
  });

  @override
  Widget build(BuildContext context) {
    final realtime = service ?? RealtimeService();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return ValueListenableBuilder<List<CollaboratorPresence>>(
      valueListenable: realtime.activeCollaborators,
      builder: (context, collaborators, _) {
        final inRoom = collaborators
            .where((c) => c.pocketId == pocketId && c.status != CollaboratorStatus.offline)
            .toList();

        final typingCollaborators =
            inRoom.where((c) => c.status == CollaboratorStatus.typing).toList();

        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: typingCollaborators.isNotEmpty
                  ? const Color(0xFF8B5CF6).withValues(alpha: 0.5)
                  : (isDark ? Colors.white12 : Colors.black12),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  // Pulsing green online beacon
                  Container(
                    width: 9,
                    height: 9,
                    decoration: BoxDecoration(
                      color: const Color(0xFF10B981),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF10B981).withValues(alpha: 0.6),
                          blurRadius: 6,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    inRoom.isEmpty
                        ? 'Live Presence Ready'
                        : '${inRoom.length} collaborator${inRoom.length > 1 ? 's' : ''} in pocket',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: isDark ? Colors.grey[200] : Colors.grey[800],
                    ),
                  ),
                  const Spacer(),
                  // Collaborator Avatar Stack
                  if (inRoom.isNotEmpty)
                    SizedBox(
                      height: 24,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (int i = 0; i < inRoom.length && i < 4; i++)
                            Align(
                              widthFactor: 0.7,
                              child: _buildCollaboratorAvatar(inRoom[i]),
                            ),
                          if (inRoom.length > 4)
                            Align(
                              widthFactor: 0.7,
                              child: CircleAvatar(
                                radius: 12,
                                backgroundColor: Colors.grey[700],
                                child: Text(
                                  '+${inRoom.length - 4}',
                                  style: const TextStyle(fontSize: 10, color: Colors.white),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  if (onPlaygroundTap != null) ...[
                    const SizedBox(width: 6),
                    InkWell(
                      onTap: onPlaygroundTap,
                      borderRadius: BorderRadius.circular(8),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        child: Row(
                          children: [
                            const Icon(Icons.bolt_rounded, size: 14, color: Color(0xFF2563EB)),
                            const SizedBox(width: 2),
                            const Text(
                              'Test',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF2563EB),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              // Typing / Activity Indicator
              if (typingCollaborators.isNotEmpty) ...[
                const SizedBox(height: 6),
                _buildTypingIndicator(typingCollaborators.first),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildCollaboratorAvatar(CollaboratorPresence c) {
    final isTyping = c.status == CollaboratorStatus.typing;

    return Tooltip(
      message: '${c.userName}${c.action != null ? ' (${c.action})' : ''}',
      child: Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: isTyping ? const Color(0xFF8B5CF6) : const Color(0xFF10B981),
            width: 1.8,
          ),
        ),
        child: CircleAvatar(
          radius: 11,
          backgroundColor: const Color(0xFF3B82F6),
          child: Text(
            c.userName.isNotEmpty ? c.userName[0].toUpperCase() : '?',
            style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.white),
          ),
        ),
      ),
    );
  }

  Widget _buildTypingIndicator(CollaboratorPresence c) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFF8B5CF6).withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.edit_note_rounded, size: 14, color: Color(0xFF8B5CF6)),
          const SizedBox(width: 4),
          Text(
            '${c.userName} ${c.action ?? "is typing..."}',
            style: const TextStyle(
              fontSize: 11,
              fontStyle: FontStyle.italic,
              fontWeight: FontWeight.w500,
              color: Color(0xFF8B5CF6),
            ),
          ),
          const SizedBox(width: 6),
          _AnimatedTypingDots(),
        ],
      ),
    );
  }
}

class _AnimatedTypingDots extends StatefulWidget {
  @override
  State<_AnimatedTypingDots> createState() => _AnimatedTypingDotsState();
}

class _AnimatedTypingDotsState extends State<_AnimatedTypingDots>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final val = (_controller.value * 3).floor() % 3;
        return Text(
          '.' * (val + 1),
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: Color(0xFF8B5CF6),
          ),
        );
      },
    );
  }
}
