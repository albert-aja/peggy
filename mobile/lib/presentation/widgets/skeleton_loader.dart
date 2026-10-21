import 'package:flutter/material.dart';

class SkeletonLoader extends StatefulWidget {
  final double width;
  final double height;
  final double borderRadius;
  final EdgeInsets margin;

  const SkeletonLoader({
    super.key,
    this.width = double.infinity,
    this.height = 20,
    this.borderRadius = 8,
    this.margin = const EdgeInsets.all(0),
  });

  @override
  State<SkeletonLoader> createState() => _SkeletonLoaderState();
}

class _SkeletonLoaderState extends State<SkeletonLoader>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<Color?> _colorAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    )..repeat(reverse: true);

    _colorAnimation = ColorTween(
      begin: Colors.grey[300],
      end: Colors.grey[200],
    ).animate(_animationController);
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: widget.margin,
      width: widget.width,
      height: widget.height,
      decoration: BoxDecoration(
        color: _colorAnimation.value,
        borderRadius: BorderRadius.circular(widget.borderRadius),
      ),
    );
  }
}

/// Skeleton for balance card
class SkeletonBalanceCard extends StatelessWidget {
  const SkeletonBalanceCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey[300]!, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SkeletonLoader(
            width: 100,
            height: 16,
            borderRadius: 8,
            margin: const EdgeInsets.only(bottom: 12),
          ),
          SkeletonLoader(
            width: 200,
            height: 32,
            borderRadius: 8,
            margin: const EdgeInsets.only(bottom: 20),
          ),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SkeletonLoader(
                      width: 60,
                      height: 12,
                      borderRadius: 6,
                      margin: const EdgeInsets.only(bottom: 8),
                    ),
                    SkeletonLoader(width: 80, height: 20, borderRadius: 8),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SkeletonLoader(
                      width: 60,
                      height: 12,
                      borderRadius: 6,
                      margin: const EdgeInsets.only(bottom: 8),
                    ),
                    SkeletonLoader(width: 80, height: 20, borderRadius: 8),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Skeleton for transaction card
class SkeletonTransactionCard extends StatelessWidget {
  const SkeletonTransactionCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[300]!, width: 1),
      ),
      child: Row(
        children: [
          // Icon placeholder
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          const SizedBox(width: 12),
          // Content
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SkeletonLoader(
                  width: 120,
                  height: 14,
                  borderRadius: 6,
                  margin: const EdgeInsets.only(bottom: 6),
                ),
                SkeletonLoader(width: 80, height: 12, borderRadius: 6),
              ],
            ),
          ),
          // Amount placeholder
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              SkeletonLoader(
                width: 60,
                height: 14,
                borderRadius: 6,
                margin: const EdgeInsets.only(bottom: 6),
              ),
              SkeletonLoader(width: 50, height: 12, borderRadius: 6),
            ],
          ),
        ],
      ),
    );
  }
}

/// Skeleton for dashboard
class SkeletonDashboard extends StatelessWidget {
  const SkeletonDashboard({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      children: [
        const SkeletonBalanceCard(),
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: SkeletonLoader(width: 150, height: 18, borderRadius: 8),
        ),
        const SkeletonTransactionCard(),
        const SkeletonTransactionCard(),
        const SkeletonTransactionCard(),
        const SkeletonTransactionCard(),
      ],
    );
  }
}
