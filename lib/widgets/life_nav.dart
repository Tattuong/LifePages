import 'package:flutter/material.dart';

import '../core/constants/app_strings.dart';

class LifeBottomNav extends StatelessWidget {
  final int index;
  final ValueChanged<int> onTap;

  const LifeBottomNav({super.key, required this.index, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: Color(0xFFF7F3EA),
        border: Border(top: BorderSide(color: Color(0xFFE7E1D6))),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 58,
          child: Row(
            children: [
              _Item(icon: Icons.home_outlined, selectedIcon: Icons.home_rounded, label: AppStrings.t(context, 'tabHome'), selected: index == 0, onTap: () => onTap(0)),
              _Item(icon: Icons.favorite_border_rounded, selectedIcon: Icons.favorite_rounded, label: AppStrings.t(context, 'tabWishes'), selected: index == 1, onTap: () => onTap(1)),
              _Item(icon: Icons.menu_book_outlined, selectedIcon: Icons.menu_book_rounded, label: AppStrings.t(context, 'tabJournal'), selected: index == 2, onTap: () => onTap(2)),
              _Item(icon: Icons.more_horiz_rounded, selectedIcon: Icons.more_horiz_rounded, label: AppStrings.t(context, 'tabMore'), selected: index == 3, onTap: () => onTap(3)),
            ],
          ),
        ),
      ),
    );
  }
}

class _Item extends StatelessWidget {
  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _Item({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = selected ? const Color(0xFF3E5344) : const Color(0xFF8A8478);
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(selected ? selectedIcon : icon, color: color, size: 22),
            const SizedBox(height: 2),
            Text(label, style: TextStyle(fontFamily: 'Outfit', fontSize: 11, fontWeight: FontWeight.w500, color: color)),
          ],
        ),
      ),
    );
  }
}

class WishSprig extends StatelessWidget {
  const WishSprig({super.key});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(painter: _SprigPainter(), size: const Size(88, 36));
  }
}

class _SprigPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final leaf = Paint()..color = const Color(0xFF6E8B6A);
    final stem = Paint()
      ..color = const Color(0xFF6E8B6A)
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;
    final dash = Paint()
      ..color = const Color(0xFFE7B3A8)
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    final c = Offset(size.width / 2, size.height * 0.72);
    canvas.drawLine(c, Offset(c.dx, c.dy - 16), stem);
    canvas.drawLine(c, Offset(c.dx - 12, c.dy - 18), stem);
    canvas.drawLine(c, Offset(c.dx + 12, c.dy - 16), stem);
    canvas.drawOval(Rect.fromCenter(center: Offset(c.dx, c.dy - 22), width: 8, height: 14), leaf);
    canvas.drawOval(Rect.fromCenter(center: Offset(c.dx - 14, c.dy - 20), width: 12, height: 7), leaf);
    canvas.drawOval(Rect.fromCenter(center: Offset(c.dx + 14, c.dy - 18), width: 12, height: 7), leaf);
    canvas.drawLine(Offset(c.dx - 22, c.dy - 28), Offset(c.dx - 16, c.dy - 24), dash);
    canvas.drawLine(Offset(c.dx + 16, c.dy - 28), Offset(c.dx + 22, c.dy - 23), dash);
    canvas.drawLine(Offset(c.dx - 4, c.dy - 32), Offset(c.dx + 2, c.dy - 28), dash);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
