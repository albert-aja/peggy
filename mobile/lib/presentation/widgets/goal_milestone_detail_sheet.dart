import 'package:peggy/domain/services/peep_shield_service.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:peggy/data/models/goal.dart';
import 'package:peggy/data/models/pocket.dart';
import 'package:peggy/domain/services/goal_service.dart';
import 'package:peggy/domain/services/pocket_service.dart';

/// Interactive modal bottom sheet providing in-depth milestone tracking,
/// visual progress gauge, saving pace diagnostics, and collaborative
/// shared goal pocket interactions.
class GoalMilestoneDetailSheet extends StatefulWidget {
  final Goal goal;
  final String symbol;

  const GoalMilestoneDetailSheet({
    super.key,
    required this.goal,
    this.symbol = 'Rp',
  });

  static Future<void> show(BuildContext context, Goal goal, {String symbol = 'Rp'}) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => GoalMilestoneDetailSheet(goal: goal, symbol: symbol),
    );
  }

  @override
  State<GoalMilestoneDetailSheet> createState() => _GoalMilestoneDetailSheetState();
}

class _GoalMilestoneDetailSheetState extends State<GoalMilestoneDetailSheet> {
  final GoalService _goalService = GoalService();
  final PocketService _pocketService = PocketService();
  late Goal _currentGoal;

  @override
  void initState() {
    super.initState();
    _currentGoal = widget.goal;
    _goalService.addListener(_refreshGoal);
  }

  @override
  void dispose() {
    _goalService.removeListener(_refreshGoal);
    super.dispose();
  }

  void _refreshGoal() {
    final updated = _goalService.goals.firstWhere(
      (g) => g.id == _currentGoal.id,
      orElse: () => _currentGoal,
    );
    if (mounted) {
      setState(() => _currentGoal = updated);
    }
  }

  void _showContributeDialog() {
    final pockets = _pocketService.getAll();
    final amountCtrl = TextEditingController(
      text: _currentGoal.remainingAmount > 0
          ? (_currentGoal.remainingAmount > 500000 ? '500000' : _currentGoal.remainingAmount.toStringAsFixed(0))
          : '250000',
    );
    final noteCtrl = TextEditingController();
    final nameCtrl = TextEditingController(text: 'You');
    String? selectedPocketId = _currentGoal.pocketId ?? (pockets.isNotEmpty ? pockets.first.id : null);

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.green.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.savings_rounded, color: Colors.green, size: 22),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  _currentGoal.isShared ? 'Contribute to Shared Goal' : 'Allocate Savings',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Deposit funds toward ${_currentGoal.title}',
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                ),
                const SizedBox(height: 14),
                if (_currentGoal.isShared) ...[
                  TextField(
                    controller: nameCtrl,
                    decoration: InputDecoration(
                      labelText: 'Contributor Name',
                      prefixIcon: const Icon(Icons.person_outline, size: 18),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                TextField(
                  controller: amountCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: 'Amount (${widget.symbol})',
                    prefixIcon: const Icon(Icons.payments_outlined, size: 18),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  ),
                ),
                const SizedBox(height: 12),
                if (pockets.isNotEmpty) ...[
                  DropdownButtonFormField<String>(
                    value: selectedPocketId,
                    decoration: InputDecoration(
                      labelText: 'Fund from Pocket',
                      prefixIcon: const Icon(Icons.wallet, size: 18),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    ),
                    items: pockets.map((p) {
                      return DropdownMenuItem(
                        value: p.id,
                        child: Text('${p.name} (${p.formattedBalance})', style: const TextStyle(fontSize: 13)),
                      );
                    }).toList(),
                    onChanged: (val) => setDialogState(() => selectedPocketId = val),
                  ),
                  const SizedBox(height: 12),
                ],
                TextField(
                  controller: noteCtrl,
                  decoration: InputDecoration(
                    labelText: 'Cheer Note (Optional)',
                    hintText: 'e.g. For our flight ticket! ✈️',
                    prefixIcon: const Icon(Icons.chat_bubble_outline, size: 18),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Theme.of(context).primaryColor,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: () async {
                final amt = double.tryParse(amountCtrl.text.replaceAll(',', '').trim()) ?? 0.0;
                if (amt <= 0) return;
                try {
                  await _goalService.addContribution(
                    goalId: _currentGoal.id,
                    amount: amt,
                    userName: nameCtrl.text.trim().isNotEmpty ? nameCtrl.text.trim() : 'You',
                    pocketId: selectedPocketId,
                    note: noteCtrl.text.trim().isNotEmpty ? noteCtrl.text.trim() : null,
                  );
                  if (mounted) {
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Deposited ${widget.symbol} ${PeepMask.fmt(NumberFormat('#,###'), amt)} to ${_currentGoal.title}! 🎉'),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  }
                } catch (e) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(e.toString())),
                  );
                }
              },
              child: const Text('Contribute'),
            ),
          ],
        ),
      ),
    );
  }

  void _showInviteCollaboratorDialog() {
    final nameCtrl = TextEditingController();
    final emailCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.blue.withOpacity(0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.group_add_rounded, color: Colors.blue, size: 22),
            ),
            const SizedBox(width: 10),
            const Expanded(
              child: Text('Invite Collaborator', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Invite a partner or friend to save together toward this goal pocket.',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: nameCtrl,
              autofocus: true,
              decoration: InputDecoration(
                labelText: 'Partner Name *',
                prefixIcon: const Icon(Icons.person_outline, size: 18),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: emailCtrl,
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(
                labelText: 'Email Address (Optional)',
                prefixIcon: const Icon(Icons.email_outlined, size: 18),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              final name = nameCtrl.text.trim();
              if (name.isEmpty) return;
              await _goalService.inviteCollaborator(
                goalId: _currentGoal.id,
                name: name,
                email: emailCtrl.text.trim().isNotEmpty ? emailCtrl.text.trim() : null,
              );
              if (mounted) {
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('$name invited to ${_currentGoal.title}! 👥'),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              }
            },
            child: const Text('Add Member'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final goal = _currentGoal;
    final milestones = goal.milestones;
    final currentMilestone = goal.currentMilestone;
    final achievedCount = milestones.where((m) => m.isAchieved).length;

    return Container(
      height: MediaQuery.of(context).size.height * 0.88,
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          // Drag handle
          Center(
            child: Container(
              margin: const EdgeInsets.only(top: 12, bottom: 8),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade400,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),

          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 16, 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              goal.title,
                              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (goal.isShared) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: Colors.purple.withOpacity(0.12),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.groups_rounded, size: 12, color: Colors.purple),
                                  SizedBox(width: 4),
                                  Text('Shared', style: TextStyle(fontSize: 11, color: Colors.purple, fontWeight: FontWeight.bold)),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        goal.description ?? 'Savings Goal Pocket',
                        style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),

          const Divider(height: 1),

          // Scrollable Body
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
              children: [
                // 1. Progress & Milestone Gauge Card
                _buildProgressGaugeCard(context, goal, currentMilestone, achievedCount),

                const SizedBox(height: 16),

                // 2. Milestone Stepper & Checkpoints Timeline
                _buildMilestoneTimeline(context, milestones, goal),

                const SizedBox(height: 16),

                // 3. Saving Pace & Projection Card
                _buildPaceProjectionCard(context, goal),

                const SizedBox(height: 16),

                // 4. Collaborative Shared Goal Section
                _buildCollaborativeSection(context, goal),

                const SizedBox(height: 16),

                // 5. Contribution History Feed
                if (goal.contributions.isNotEmpty)
                  _buildContributionHistory(context, goal),

                const SizedBox(height: 24),
              ],
            ),
          ),

          // Bottom Action Bar
          Container(
            padding: EdgeInsets.fromLTRB(20, 12, 20, MediaQuery.of(context).padding.bottom + 12),
            decoration: BoxDecoration(
              color: theme.cardColor,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.04),
                  blurRadius: 8,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _showContributeDialog,
                    icon: const Icon(Icons.add_rounded, size: 20),
                    label: Text(goal.isShared ? 'Contribute Funds' : 'Allocate Savings'),
                    style: FilledButton.styleFrom(
                      backgroundColor: theme.primaryColor,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProgressGaugeCard(
    BuildContext context,
    Goal goal,
    GoalMilestone? currentMilestone,
    int achievedCount,
  ) {
    final theme = Theme.of(context);
    final ratio = goal.progressRatio;
    final percentage = goal.percentage;
    final formatter = NumberFormat('#,###');

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            theme.primaryColor.withOpacity(0.12),
            theme.primaryColor.withOpacity(0.03),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: theme.primaryColor.withOpacity(0.2)),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: theme.primaryColor.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(Icons.speed_rounded, color: theme.primaryColor, size: 20),
                  ),
                  const SizedBox(width: 10),
                  const Text('Progress Visualization', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: theme.primaryColor.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '$achievedCount of 4 Milestones',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: theme.primaryColor),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Circular progress ring
          Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: 140,
                height: 140,
                child: CircularProgressIndicator(
                  value: ratio,
                  strokeWidth: 12,
                  backgroundColor: Colors.grey.shade200,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    goal.isFullyFunded ? Colors.green : theme.primaryColor,
                  ),
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '$percentage%',
                    style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold, letterSpacing: -0.5),
                  ),
                  Text(
                    goal.isFullyFunded ? 'Ready to buy!' : 'Funded',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: goal.isFullyFunded ? Colors.green : Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
            ],
          ),

          const SizedBox(height: 20),

          // Allocated vs Target row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              Column(
                children: [
                  Text('Allocated', style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
                  const SizedBox(height: 2),
                  Text(
                    '${widget.symbol} ${formatter.format(goal.allocatedAmount)}',
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.blueAccent),
                  ),
                ],
              ),
              Container(width: 1, height: 26, color: Colors.grey.shade300),
              Column(
                children: [
                  Text('Target', style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
                  const SizedBox(height: 2),
                  Text(
                    '${widget.symbol} ${formatter.format(goal.targetAmount)}',
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              Container(width: 1, height: 26, color: Colors.grey.shade300),
              Column(
                children: [
                  Text('Remaining', style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
                  const SizedBox(height: 2),
                  Text(
                    '${widget.symbol} ${formatter.format(goal.remainingAmount)}',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: goal.remainingAmount == 0 ? Colors.green : Colors.orange.shade800,
                    ),
                  ),
                ],
              ),
            ],
          ),

          if (currentMilestone != null) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: currentMilestone.color.withOpacity(0.12),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: currentMilestone.color.withOpacity(0.3)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(currentMilestone.icon, size: 18, color: currentMilestone.color),
                  const SizedBox(width: 8),
                  Text(
                    'Current Tier: ${currentMilestone.title} (${currentMilestone.targetPercentage}%)',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: currentMilestone.color,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMilestoneTimeline(
    BuildContext context,
    List<GoalMilestone> milestones,
    Goal goal,
  ) {
    final theme = Theme.of(context);
    final formatter = NumberFormat('#,###');

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(Icons.flag_rounded, color: Colors.amber, size: 20),
                  SizedBox(width: 8),
                  Text('Milestone Tracking', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                ],
              ),
              Text(
                '4 Target Tiers',
                style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Stepper of 4 milestones
          ...milestones.map((m) {
            final isAchieved = m.isAchieved;
            final isNext = !isAchieved && (goal.nextMilestone?.level == m.level);

            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: isAchieved
                          ? m.color.withOpacity(0.15)
                          : (isNext ? Colors.blue.withOpacity(0.1) : Colors.grey.shade100),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isAchieved ? m.color : (isNext ? Colors.blue : Colors.grey.shade300),
                        width: isAchieved || isNext ? 2 : 1,
                      ),
                    ),
                    child: Icon(
                      isAchieved ? Icons.check_circle_rounded : m.icon,
                      size: 20,
                      color: isAchieved ? m.color : (isNext ? Colors.blue : Colors.grey.shade400),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '${m.targetPercentage}% • ${m.title}',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: isAchieved ? null : Colors.grey.shade700,
                              ),
                            ),
                            Text(
                              '${widget.symbol} ${formatter.format(m.targetAmount)}',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: isAchieved ? m.color : Colors.grey.shade600,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          isAchieved
                              ? 'Unlocked! ${m.description}'
                              : (isNext
                                  ? 'Next milestone! ${widget.symbol} ${formatter.format(m.targetAmount - goal.allocatedAmount)} to reach'
                                  : m.description),
                          style: TextStyle(
                            fontSize: 11,
                            color: isAchieved ? Colors.green.shade700 : Colors.grey.shade500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildPaceProjectionCard(BuildContext context, Goal goal) {
    final theme = Theme.of(context);
    final formatter = NumberFormat('#,###');
    final days = goal.daysUntilTarget;
    final monthlyNeeded = goal.monthlySavingNeeded;
    final status = goal.paceStatus;

    Color statusColor = Colors.green;
    if (status == 'Pacing Needed') statusColor = Colors.orange;
    if (status == 'Past Target Date') statusColor = Colors.red;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(Icons.calendar_month_rounded, color: Colors.indigo, size: 20),
                  SizedBox(width: 8),
                  Text('Saving Pace & Projection', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: statusColor.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  status,
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: statusColor),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Target Date', style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
                      const SizedBox(height: 4),
                      Text(
                        goal.targetDate != null ? DateFormat('d MMM yyyy').format(goal.targetDate!) : 'Not set',
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                      ),
                      if (days != null) ...[
                        const SizedBox(height: 2),
                        Text('$days days remaining', style: TextStyle(fontSize: 11, color: Colors.grey.shade500)),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Monthly Pace Needed', style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
                      const SizedBox(height: 4),
                      Text(
                        monthlyNeeded > 0 ? '${widget.symbol} ${formatter.format(monthlyNeeded)}/mo' : 'Completed',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: monthlyNeeded > 0 ? Colors.indigo : Colors.green,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text('To finish on time', style: TextStyle(fontSize: 11, color: Colors.grey.shade500)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCollaborativeSection(BuildContext context, Goal goal) {
    final theme = Theme.of(context);
    final formatter = NumberFormat('#,###');

    if (!goal.isShared) {
      return Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: theme.cardColor,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.purple.withOpacity(0.12),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.group_add_rounded, color: Colors.purple, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Save Together with Friends', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 2),
                  Text(
                    'Convert this goal into a shared envelope to invite partner or friends.',
                    style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            OutlinedButton(
              onPressed: () async {
                await _goalService.toggleSharedGoal(goalId: goal.id, isShared: true);
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Goal converted to Shared Goal Pocket! 👥')),
                  );
                }
              },
              style: OutlinedButton.styleFrom(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              child: const Text('Share Goal', style: TextStyle(fontSize: 12)),
            ),
          ],
        ),
      );
    }

    // Collaborative section active
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.purple.withOpacity(0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: Colors.purple.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.groups_rounded, color: Colors.purple, size: 18),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Collaborative Goal Pocket (${goal.members.length} Members)',
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              IconButton(
                icon: const Icon(Icons.person_add_alt_1_rounded, size: 20, color: Colors.purple),
                tooltip: 'Invite Collaborator',
                onPressed: _showInviteCollaboratorDialog,
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Member cards list
          ...goal.members.map((m) {
            final sharePercent = goal.allocatedAmount > 0
                ? ((m.totalContributed / goal.allocatedAmount) * 100).round()
                : 0;

            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.purple.withOpacity(0.04),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 16,
                    backgroundColor: Colors.purple.shade100,
                    child: Text(
                      m.name.isNotEmpty ? m.name[0].toUpperCase() : 'C',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.purple),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(m.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                        Text(
                          '${m.role.toUpperCase()} • $sharePercent% of savings',
                          style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '${widget.symbol} ${formatter.format(m.totalContributed)}',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.purple),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildContributionHistory(BuildContext context, Goal goal) {
    final theme = Theme.of(context);
    final formatter = NumberFormat('#,###');

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.history_rounded, color: Colors.grey, size: 20),
              SizedBox(width: 8),
              Text('Contribution Timeline', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 12),
          ...goal.contributions.map((c) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    margin: const EdgeInsets.only(top: 2),
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(color: Colors.green, shape: BoxShape.circle),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(c.userName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                            Text(
                              '+${widget.symbol} ${formatter.format(c.amount)}',
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.green),
                            ),
                          ],
                        ),
                        if (c.note != null && c.note!.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text('"${c.note}"', style: TextStyle(fontSize: 12, fontStyle: FontStyle.italic, color: Colors.grey.shade700)),
                        ],
                        const SizedBox(height: 2),
                        Text(
                          '${DateFormat('d MMM yyyy, HH:mm').format(c.date)}${c.sourcePocketName != null ? ' via ${c.sourcePocketName}' : ''}',
                          style: TextStyle(fontSize: 10, color: Colors.grey.shade500),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}
