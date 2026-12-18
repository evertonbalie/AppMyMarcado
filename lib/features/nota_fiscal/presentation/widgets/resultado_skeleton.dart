import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

/// Placeholder animado exibido enquanto a nota é consultada.
class ResultadoSkeleton extends StatelessWidget {
  const ResultadoSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return Shimmer.fromColors(
      baseColor: isDark ? scheme.surfaceContainerHigh : scheme.surfaceContainerHighest,
      highlightColor: isDark ? scheme.surfaceContainerHighest : scheme.surface,
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          const _SkeletonBox(height: 196, radius: 28),
          const SizedBox(height: 28),
          Row(
            children: const [
              _SkeletonBox(width: 92, height: 20, radius: 8),
              Spacer(),
              _SkeletonBox(width: 64, height: 16, radius: 8),
            ],
          ),
          const SizedBox(height: 16),
          ...List.generate(
            6,
            (_) => const Padding(
              padding: EdgeInsets.only(bottom: 10),
              child: _SkeletonBox(height: 74, radius: 18),
            ),
          ),
        ],
      ),
    );
  }
}

class _SkeletonBox extends StatelessWidget {
  const _SkeletonBox({this.width, required this.height, required this.radius});

  final double? width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(radius)),
    );
  }
}
