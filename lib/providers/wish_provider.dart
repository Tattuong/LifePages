import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import '../core/services/storage_service.dart';
import '../models/wish.dart';
import 'shop_provider.dart';

class WishProvider extends ChangeNotifier {
  static const _wishesKey = 'lp_wishes';
  static const _reviewDayKey = 'lp_review_weekday';
  static const _reviewDateKey = 'lp_last_review';
  static const _demoIds = {'pottery', 'sunrise', 'weekend', 'trail', 'city', 'lights', 'made'};

  final ShopProvider shop;
  final List<Wish> wishes = [];
  int reviewWeekday = DateTime.sunday;
  String? lastReviewDate;

  final Future<void> Function()? onCompleted;

  WishProvider(this.shop, {this.onCompleted});

  List<Wish> lane(WishLane lane) => [for (final wish in wishes) if (wish.lane == lane) wish];

  Wish? find(String id) {
    for (final wish in wishes) {
      if (wish.id == id) return wish;
    }
    return null;
  }

  bool get reviewDue {
    final today = _dayKey(DateTime.now());
    return DateTime.now().weekday == reviewWeekday && lastReviewDate != today;
  }

  Future<void> init() async {
    reviewWeekday = await StorageService.instance.getInt(_reviewDayKey) ?? DateTime.sunday;
    lastReviewDate = await StorageService.instance.getString(_reviewDateKey);
    final raw = await StorageService.instance.getString(_wishesKey);
    wishes.clear();
    if (raw != null && raw.isNotEmpty) {
      final list = jsonDecode(raw) as List;
      wishes.addAll(list.map((item) => Wish.fromJson(Map<String, dynamic>.from(item as Map))));
      final before = wishes.length;
      wishes.removeWhere((wish) => _demoIds.contains(wish.id));
      if (wishes.length != before) await _save();
    }
    await StorageService.instance.remove('lp_board_seed');
    notifyListeners();
  }

  Future<bool> add({
    required String title,
    String subtitle = '',
    String why = '',
    String firstStep = '',
  }) async {
    if (wishes.length >= shop.maxArchive) return false;
    wishes.insert(
      0,
      Wish(
        id: const Uuid().v4(),
        title: title.trim(),
        subtitle: subtitle.trim(),
        why: why.trim(),
        steps: firstStep.trim().isEmpty ? [] : [WishStep(text: firstStep.trim())],
        tint: wishes.length % 6,
      ),
    );
    await _save();
    notifyListeners();
    return true;
  }

  Future<void> setLane(String id, WishLane lane) async {
    final wish = find(id);
    if (wish == null || wish.lane == WishLane.done) return;
    wish.lane = lane;
    await _save();
    notifyListeners();
  }

  Future<void> toggleFavorite(String id) async {
    final wish = find(id);
    if (wish == null) return;
    wish.favorite = !wish.favorite;
    await _save();
    notifyListeners();
  }

  Future<void> toggleStep(String id, int index) async {
    final wish = find(id);
    if (wish == null || index < 0 || index >= wish.steps.length) return;
    wish.steps[index].done = !wish.steps[index].done;
    await _save();
    notifyListeners();
  }

  Future<void> addStep(String id, String text) async {
    final wish = find(id);
    if (wish == null || text.trim().isEmpty) return;
    wish.steps.add(WishStep(text: text.trim()));
    await _save();
    notifyListeners();
  }

  Future<void> setTargetMonth(String id, int month) async {
    final wish = find(id);
    if (wish == null) return;
    wish.targetMonth = month.clamp(1, 12);
    await _save();
    notifyListeners();
  }

  Future<void> setWhy(String id, String why) async {
    final wish = find(id);
    if (wish == null) return;
    wish.why = why.trim();
    await _save();
    notifyListeners();
  }

  Future<String> _storePhoto(List<int> bytes) async {
    final dir = await getApplicationDocumentsDirectory();
    final folder = Directory('${dir.path}/lp_photos');
    await folder.create(recursive: true);
    final dest = File('${folder.path}/${const Uuid().v4()}.jpg');
    await dest.writeAsBytes(bytes, flush: true);
    return dest.path;
  }

  Future<void> setCover(String id, List<int> bytes) async {
    final wish = find(id);
    if (wish == null || bytes.isEmpty) return;
    wish.coverPath = await _storePhoto(bytes);
    await _save();
    notifyListeners();
  }

  Future<void> addProgressPhoto(String id, List<int> bytes) async {
    final wish = find(id);
    if (wish == null || bytes.isEmpty) return;
    final path = await _storePhoto(bytes);
    wish.photos.add(path);
    wish.coverPath = path;
    await _save();
    notifyListeners();
  }

  Future<void> complete(String id, String reflection) async {
    final wish = find(id);
    if (wish == null || wish.lane == WishLane.done) return;
    wish.lane = WishLane.done;
    wish.reflection = reflection.trim();
    wish.completedAt = DateTime.now();
    await _save();
    notifyListeners();
    unawaited(onCompleted?.call());
    await shop.rewardForTestComplete();
  }

  Future<void> setReviewWeekday(int weekday) async {
    reviewWeekday = weekday.clamp(1, 7);
    await StorageService.instance.saveInt(_reviewDayKey, reviewWeekday);
    notifyListeners();
  }

  Future<void> markReviewed() async {
    lastReviewDate = _dayKey(DateTime.now());
    await StorageService.instance.saveString(_reviewDateKey, lastReviewDate!);
    notifyListeners();
  }

  Future<void> _save() async {
    await StorageService.instance.saveString(
      _wishesKey,
      jsonEncode([for (final wish in wishes) wish.toJson()]),
    );
  }

  String _dayKey(DateTime date) => '${date.year}-${date.month}-${date.day}';
}
