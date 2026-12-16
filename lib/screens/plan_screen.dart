import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../core/constants/app_colors.dart';
import '../core/constants/app_strings.dart';
import '../core/navigation/app_navigator.dart';
import '../models/wish.dart';
import '../providers/wish_provider.dart';
import '../widgets/account_sheet.dart';
import '../widgets/ad_banner_slot.dart';
import '../widgets/app_scaffold.dart';
import '../widgets/app_toast.dart';
import '../widgets/app_ui.dart';
import '../widgets/life_nav.dart';
import '../widgets/wish_widgets.dart';
import 'memory_screen.dart';

class PlanScreen extends StatelessWidget {
  final String wishId;

  const PlanScreen({super.key, required this.wishId});

  @override
  Widget build(BuildContext context) {
    final wish = context.watch<WishProvider>().find(wishId);
    if (wish == null) {
      return const FtrScaffold(body: Center(child: Text('Wish not found')));
    }
    final ink = AppColors.inkOf(context);
    final muted = AppColors.secondaryInk(context);
    final line = wish.tagline.isNotEmpty ? wish.tagline : wish.subtitle;
    return FtrScaffold(
      extendBody: false,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 2, 4, 0),
              child: Row(
                children: [
                  TextButton.icon(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.chevron_left_rounded, color: Color(0xFF2A332C)),
                    label: Text(AppStrings.t(context, 'back'), style: AppTypography.body(size: 16, color: const Color(0xFF2A332C))),
                  ),
                  const Spacer(),
                  IconButton(
                    tooltip: 'Save progress',
                    onPressed: () => saveLifeProgress(context),
                    icon: const Icon(Icons.cloud_upload_outlined),
                  ),
                  IconButton(
                    onPressed: () => context.read<WishProvider>().toggleFavorite(wish.id),
                    icon: Icon(
                      wish.favorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                      color: const Color(0xFF2A332C),
                    ),
                  ),
                  PopupMenuButton<String>(
                    key: const Key('plan-more'),
                    icon: const Icon(Icons.more_horiz_rounded, color: Color(0xFF2A332C)),
                    onSelected: (value) => _menu(context, wish, value),
                    itemBuilder: (context) => [
                      if (wish.lane == WishLane.someday) PopupMenuItem(value: 'month', child: Text(AppStrings.t(context, 'moveToMonth'))),
                      if (wish.lane == WishLane.month) PopupMenuItem(value: 'someday', child: Text(AppStrings.t(context, 'moveToSomeday'))),
                      PopupMenuItem(value: 'step', child: Text(AppStrings.t(context, 'addStep'))),
                      PopupMenuItem(value: 'cover', child: Text(AppStrings.t(context, 'setCover'))),
                      if (wish.lane != WishLane.done) PopupMenuItem(value: 'complete', child: Text(AppStrings.t(context, 'markComplete'))),
                    ],
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: SizedBox(
                      height: 188,
                      width: double.infinity,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          WishCover(wish: wish),
                          const DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.center,
                                end: Alignment.bottomCenter,
                                colors: [Colors.transparent, Color(0xB31C241C)],
                              ),
                            ),
                          ),
                          Positioned(
                            left: 16,
                            right: 16,
                            bottom: 14,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  wish.title,
                                  style: AppTypography.title(size: 28, color: Colors.white).copyWith(fontStyle: FontStyle.italic, fontWeight: FontWeight.w600),
                                ),
                                if (line.isNotEmpty)
                                  Text(line, style: AppTypography.body(size: 14, color: Colors.white.withValues(alpha: 0.92)).copyWith(fontWeight: FontWeight.w400)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(AppStrings.t(context, 'whyTitle'), style: AppTypography.title(size: 18, context: context)),
                  const SizedBox(height: 6),
                  Text(
                    wish.why.isEmpty ? AppStrings.t(context, 'whyEmpty') : wish.why,
                    style: AppTypography.body(size: 14, color: muted, context: context).copyWith(height: 1.35, fontWeight: FontWeight.w400),
                  ),
                  const SizedBox(height: 12),
                  Text(AppStrings.t(context, 'steps'), style: AppTypography.title(size: 18, context: context)),
                  const SizedBox(height: 6),
                  for (var i = 0; i < wish.steps.length; i++)
                    InkWell(
                      onTap: wish.lane == WishLane.done ? null : () => context.read<WishProvider>().toggleStep(wish.id, i),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(
                          children: [
                            _Check(done: wish.steps[i].done),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(wish.steps[i].text, style: AppTypography.body(size: 15, color: ink, context: context).copyWith(fontWeight: FontWeight.w500)),
                            ),
                            Icon(Icons.drag_handle_rounded, color: muted.withValues(alpha: 0.7), size: 20),
                          ],
                        ),
                      ),
                    ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _ActionCard(
                          icon: Icons.calendar_today_outlined,
                          label: AppStrings.t(context, 'targetMonth'),
                          child: PopupMenuButton<int>(
                            initialValue: wish.targetMonth,
                            onSelected: (month) => context.read<WishProvider>().setTargetMonth(wish.id, month),
                            itemBuilder: (context) => [
                              for (var m = 1; m <= 12; m++) PopupMenuItem(value: m, child: Text(monthNames[m - 1])),
                            ],
                            child: Row(
                              children: [
                                Text(monthNames[wish.targetMonth - 1], style: AppTypography.title(size: 16, context: context)),
                                const Icon(Icons.keyboard_arrow_down_rounded),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _ActionCard(
                          icon: Icons.add_photo_alternate_outlined,
                          label: AppStrings.t(context, 'addProgressPhoto'),
                          onTap: () => _pick(context, wish.id, progress: true),
                          child: const Center(child: _Plus()),
                        ),
                      ),
                    ],
                  ),
                  if (wish.photos.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 72,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: wish.photos.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 8),
                        itemBuilder: (context, index) {
                          final path = wish.photos[index];
                          final file = File(path);
                          return ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: AspectRatio(
                              aspectRatio: 1,
                              child: file.existsSync()
                                  ? Image.file(file, fit: BoxFit.cover)
                                  : const ColoredBox(
                                      color: Color(0xFFE7E1D6),
                                      child: Icon(Icons.broken_image_outlined, color: Color(0xFF8A8478)),
                                    ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const AdBannerSlot(),
          LifeBottomNav(index: 1, onTap: (tab) => _leave(context, tab)),
        ],
      ),
    );
  }

  void _leave(BuildContext context, int tab) {
    AppTabs.tabIndex.value = tab;
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  Future<void> _menu(BuildContext context, Wish wish, String value) async {
    final wishes = context.read<WishProvider>();
    switch (value) {
      case 'month':
        await wishes.setLane(wish.id, WishLane.month);
      case 'someday':
        await wishes.setLane(wish.id, WishLane.someday);
      case 'step':
        await _addStep(context, wish.id);
      case 'cover':
        await _pick(context, wish.id, progress: false);
      case 'complete':
        await _complete(context, wish);
    }
  }

  Future<void> _addStep(BuildContext context, String id) async {
    final controller = TextEditingController();
    final text = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(AppStrings.t(context, 'addStep')),
        content: TextField(controller: controller, autofocus: true, decoration: InputDecoration(hintText: AppStrings.t(context, 'stepHint'))),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text(AppStrings.t(context, 'cancel'))),
          FilledButton(onPressed: () => Navigator.pop(context, controller.text), child: Text(AppStrings.t(context, 'save'))),
        ],
      ),
    );
    if (text != null && context.mounted) await context.read<WishProvider>().addStep(id, text);
  }

  Future<void> _pick(BuildContext context, String id, {required bool progress}) async {
    try {
      final file = await _choosePhoto();
      if (file == null || !context.mounted) return;
      final bytes = await file.readAsBytes();
      if (bytes.isEmpty || !context.mounted) return;
      final wishes = context.read<WishProvider>();
      if (progress) {
        await wishes.addProgressPhoto(id, bytes);
      } else {
        await wishes.setCover(id, bytes);
      }
      if (context.mounted) AppToast.show(context, title: AppStrings.t(context, 'photoSaved'));
    } catch (_) {
      if (!context.mounted) return;
      AppToast.show(
        context,
        title: AppStrings.t(context, 'photoFailed'),
        icon: Icons.error_outline_rounded,
        color: const Color(0xFFB85C4A),
      );
    }
  }

  Future<XFile?> _choosePhoto() async {
    final picker = ImagePicker();
    final file = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1600,
      imageQuality: 85,
      requestFullMetadata: false,
    );
    if (file != null || !Platform.isAndroid) return file;
    try {
      final lost = await picker.retrieveLostData();
      if (lost.exception != null && lost.file == null) throw lost.exception!;
      return lost.file;
    } on UnimplementedError {
      return null;
    } on PlatformException {
      return null;
    }
  }

  Future<void> _complete(BuildContext context, Wish wish) async {
    final controller = TextEditingController();
    final text = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(AppStrings.t(context, 'howDidItFeel')),
        content: TextField(
          controller: controller,
          maxLines: 4,
          decoration: InputDecoration(hintText: AppStrings.t(context, 'reflectionHint')),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text(AppStrings.t(context, 'cancel'))),
          FilledButton(onPressed: () => Navigator.pop(context, controller.text), child: Text(AppStrings.t(context, 'save'))),
        ],
      ),
    );
    if (text == null || !context.mounted) return;
    await context.read<WishProvider>().complete(wish.id, text);
    if (!context.mounted) return;
    await Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => MemoryScreen(wishId: wish.id)),
    );
  }
}

class _Check extends StatelessWidget {
  final bool done;

  const _Check({required this.done});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        color: done ? const Color(0xFF3E5344) : Colors.transparent,
        shape: BoxShape.circle,
        border: Border.all(color: done ? const Color(0xFF3E5344) : const Color(0xFFC8C2B6), width: 1.6),
      ),
      child: done ? const Icon(Icons.check_rounded, size: 14, color: Colors.white) : null,
    );
  }
}

class _Plus extends StatelessWidget {
  const _Plus();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: const Color(0xFFD9D3C8)),
      ),
      child: const Icon(Icons.add_rounded, color: Color(0xFF2A332C)),
    );
  }
}

class _ActionCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final Widget child;
  final VoidCallback? onTap;

  const _ActionCard({required this.icon, required this.label, required this.child, this.onTap});

  @override
  Widget build(BuildContext context) {
    final card = Container(
      height: 78,
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE7E1D6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: const Color(0xFF5E6A60)),
              const SizedBox(width: 6),
              Expanded(
                child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppTypography.body(size: 12, color: const Color(0xFF5E6A60))),
              ),
            ],
          ),
          const Spacer(),
          child,
        ],
      ),
    );
    if (onTap == null) return card;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: card,
      ),
    );
  }
}
