import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../core/constants/app_colors.dart';
import '../core/constants/app_strings.dart';
import '../core/navigation/app_navigator.dart';
import '../providers/wish_provider.dart';
import '../widgets/ad_banner_slot.dart';
import '../widgets/app_scaffold.dart';
import '../widgets/app_toast.dart';
import '../widgets/app_ui.dart';
import '../widgets/life_nav.dart';
import '../widgets/wish_widgets.dart';

class MemoryScreen extends StatefulWidget {
  final String wishId;

  const MemoryScreen({super.key, required this.wishId});

  @override
  State<MemoryScreen> createState() => _MemoryScreenState();
}

class _MemoryScreenState extends State<MemoryScreen> {
  final _cardKey = GlobalKey();
  var _saving = false;

  Future<void> _export() async {
    final boundary = _cardKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
    if (boundary == null) return;
    setState(() => _saving = true);
    try {
      final image = await boundary.toImage(pixelRatio: 3);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      if (bytes == null) return;
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/lifepages-memory.png');
      await file.writeAsBytes(bytes.buffer.asUint8List(), flush: true);
      if (!mounted) return;
      await Share.shareXFiles([XFile(file.path)], text: AppStrings.t(context, 'memoryShareText'));
    } catch (_) {
      if (mounted) AppToast.show(context, title: AppStrings.t(context, 'exportFailed'));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _leave(int tab) {
    AppTabs.tabIndex.value = tab;
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final wish = context.watch<WishProvider>().find(widget.wishId);
    if (wish == null) {
      return const FtrScaffold(body: Center(child: Text('Wish not found')));
    }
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
                    onPressed: _export,
                    icon: const Icon(Icons.more_horiz_rounded, color: Color(0xFF2A332C)),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(0, 0, 0, 8),
                children: [
                  RepaintBoundary(key: _cardKey, child: MemoryCardView(wish: wish)),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.coral,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
                  ),
                  onPressed: _saving ? null : _export,
                  icon: _saving
                      ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Icon(Icons.download_rounded, size: 18),
                  label: Text(AppStrings.t(context, 'saveMemoryCard')),
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const AdBannerSlot(),
          LifeBottomNav(index: 1, onTap: _leave),
        ],
      ),
    );
  }
}
