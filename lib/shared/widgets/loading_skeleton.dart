import 'package:flutter/material.dart';

class LoadingSkeleton extends StatelessWidget {
  final int itemCount;
  final bool isList;

  const LoadingSkeleton({super.key, this.itemCount = 5, this.isList = true});

  @override
  Widget build(BuildContext context) {
    if (isList) {
      return ListView.builder(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.all(12),
        itemCount: itemCount,
        itemBuilder: (_, __) => const _SkeletonCard(),
      );
    }
    return Column(
      children: List.generate(itemCount, (_) => const _SkeletonCard()),
    );
  }
}

class _SkeletonCard extends StatelessWidget {
  const _SkeletonCard();

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Container(
        height: 88,
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              width: 44, height: 44,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(height: 14, width: 180, decoration: _box),
                  const SizedBox(height: 8),
                  Container(height: 12, width: 120, decoration: _box),
                  const SizedBox(height: 8),
                  Container(height: 10, width: 80, decoration: _box),
                ],
              ),
            ),
            Container(width: 70, height: 28, decoration: _box),
          ],
        ),
      ),
    );
  }

  BoxDecoration get _box => BoxDecoration(
    color: Colors.grey[300],
    borderRadius: BorderRadius.circular(6),
  );
}
