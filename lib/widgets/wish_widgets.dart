import 'dart:io';

import 'package:flutter/material.dart';

import '../core/constants/app_colors.dart';
import '../models/wish.dart';
import 'app_ui.dart';
import 'life_nav.dart';

class WishPalette {
  static const pairs = <List<Color>>[
    [Color(0xFFD7B89A), Color(0xFF8D6848)],
    [Color(0xFFF3C98A), Color(0xFFE07A4C)],
    [Color(0xFFB7C7A4), Color(0xFF4E6754)],
    [Color(0xFF8EC4DE), Color(0xFF2F6E90)],
    [Color(0xFFE7B3B0), Color(0xFF8A5A48)],
    [Color(0xFF7E9E86), Color(0xFF243E55)],
  ];

  static List<Color> of(int tint) => pairs[tint.abs() % pairs.length];
}

const monthNames = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

class WishCover extends StatelessWidget {
  final Wish wish;
  final BoxFit fit;

  const WishCover({super.key, required this.wish, this.fit = BoxFit.cover});

  @override
  Widget build(BuildContext context) {
    final path = wish.coverPath;
    if (path != null && File(path).existsSync()) {
      return Image.file(File(path), fit: fit, width: double.infinity, height: double.infinity);
    }
    final asset = wish.coverAsset;
    if (asset != null) {
      return Image.asset(asset, fit: fit, width: double.infinity, height: double.infinity);
    }
    final colors = WishPalette.of(wish.tint);
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ),
      ),
      child: Center(
        child: Icon(Icons.spa_outlined, color: Colors.white.withValues(alpha: 0.85), size: 36),
      ),
    );
  }
}

class WishTile extends StatelessWidget {
  final Wish wish;
  final VoidCallback onTap;
  final VoidCallback onFavorite;
  final bool expandPhoto;

  const WishTile({
    super.key,
    required this.wish,
    required this.onTap,
    required this.onFavorite,
    this.expandPhoto = false,
  });

  @override
  Widget build(BuildContext context) {
    final muted = AppColors.secondaryInk(context);
    return Material(
      color: Theme.of(context).colorScheme.surface,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (expandPhoto)
              Expanded(child: _Photo(wish: wish, onFavorite: onFavorite))
            else
              AspectRatio(aspectRatio: 1.2, child: _Photo(wish: wish, onFavorite: onFavorite)),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    wish.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.title(size: 15, context: context).copyWith(fontStyle: FontStyle.italic, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    wish.subtitle.isEmpty ? wish.why : wish.subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.body(size: 12, color: muted, context: context).copyWith(height: 1.25, fontWeight: FontWeight.w400),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Photo extends StatelessWidget {
  final Wish wish;
  final VoidCallback onFavorite;

  const _Photo({required this.wish, required this.onFavorite});

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        WishCover(wish: wish),
        Positioned(
          top: 8,
          right: 8,
          child: GestureDetector(
            onTap: onFavorite,
            child: Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.92), shape: BoxShape.circle),
              child: Icon(
                wish.favorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                size: 15,
                color: const Color(0xFF2A332C),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class MemoryCardView extends StatelessWidget {
  final Wish wish;

  const MemoryCardView({super.key, required this.wish});

  @override
  Widget build(BuildContext context) {
    final date = wish.completedAt;
    final dateLabel = date == null
        ? ''
        : '${date.day} ${monthNames[date.month - 1]} ${date.year}';
    return Container(
      color: const Color(0xFFF7F3EA),
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 36, child: WishSprig()),
          const SizedBox(height: 6),
          Text(
            'Wish completed!',
            style: AppTypography.title(size: 28, color: const Color(0xFF2A332C)).copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            'SOME MOMENTS STAY FOREVER',
            style: AppTypography.labelBold(size: 11, color: const Color(0xFF8A8478)).copyWith(letterSpacing: 1.4, fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: AspectRatio(aspectRatio: 1.35, child: WishCover(wish: wish)),
          ),
          const SizedBox(height: 14),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(wish.title, style: AppTypography.title(size: 22, color: const Color(0xFF2A332C)).copyWith(fontWeight: FontWeight.w700)),
          ),
          if (dateLabel.isNotEmpty)
            Align(
              alignment: Alignment.centerLeft,
              child: Text(dateLabel, style: AppTypography.body(size: 13, color: const Color(0xFF7A8478))),
            ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              wish.reflection.isEmpty ? wish.why : wish.reflection,
              style: AppTypography.body(size: 14, color: const Color(0xFF3A433C)),
            ),
          ),
        ],
      ),
    );
  }
}
