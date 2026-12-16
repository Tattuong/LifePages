import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:synchronized/synchronized.dart';

import '../core/services/trip_api.dart';
import '../models/daily_stars.dart';

class AccountProvider extends ChangeNotifier {
  AccountProvider({TripApi? api}) : _api = api ?? TripApi();

  final TripApi _api;
  static const _secure = FlutterSecureStorage();
  static const _prefix = 'lifepages.${TripApi.gameCode}.';
  static const _sessionKey = '${_prefix}session';
  static const _queueKey = '${_prefix}pendingPurchases';
  static const _expired = TripError('Sign in again');
  final _sessionLock = Lock();
  final _queueLock = Lock();
  final _sendLock = Lock();
  final _progressLock = Lock();
  final _pending = <Map<String, String>>[];
  Map<String, String> _session = {};
  int _generation = 0;
  int _level = 1;
  int _best = 0;
  bool _saving = false;
  bool _queueReady = false;
  bool _disposed = false;
  String? notice;

  bool get signedIn => _session['accessToken']?.isNotEmpty == true;
  String get email => _session['accountEmail'] ?? '';
  String get nickname {
    final name = _session['accountNickname']?.trim() ?? '';
    return name.isEmpty ? email.split('@').first : name;
  }

  int get level => _level;
  int get bestScore => _best;
  bool get saving => _saving;
  int get pendingCount => _pending.where(_mine).length;
  bool _mine(Map<String, String> p) =>
      p['owner'] == null || p['owner'] == email;

  void _changed() {
    if (!_disposed) notifyListeners();
  }

  Future<void> init({required int completed}) async {
    _best = completed;
    _level = completed + 1;
    try {
      final prefs = await SharedPreferences.getInstance();
      _best = max(_best, prefs.getInt('${_prefix}bestScore') ?? 0);
      _level = max(_level, prefs.getInt('${_prefix}unlockedLevel') ?? 1);
      final queue = await _secure.read(key: _queueKey);
      if (queue != null) {
        _pending.addAll((jsonDecode(queue) as List)
            .map((p) => Map<String, String>.from(p)));
      }
      _queueReady = true;
      final raw = await _secure.read(key: _sessionKey);
      if (raw != null) _session = Map<String, String>.from(jsonDecode(raw));
    } catch (_) {
      notice = 'Could not load account data. Restart LifePages to try again.';
    }
    _changed();
  }

  Future<void> _writeSession(Map<String, String> session) async {
    await _secure.write(key: _sessionKey, value: jsonEncode(session));
    _session = session;
    _changed();
  }

  Map<String, String> _tokens(Object? data) {
    if (data is! Map ||
        data['accessToken'] is! String ||
        data['refreshToken'] is! String ||
        data['accessToken'].isEmpty ||
        data['refreshToken'].isEmpty) {
      throw const TripError('Missing sign-in details.');
    }
    return {
      'accessToken': data['accessToken'],
      'refreshToken': data['refreshToken']
    };
  }

  Future<void> authenticate(
      {required String email,
      required String password,
      String? nickname}) async {
    final data = await _api
        .request(nickname == null ? '/auth/login' : '/auth/register', body: {
      'email': email.trim(),
      'password': password,
      if (nickname != null) 'nickname': nickname.trim(),
    });
    await _sessionLock.synchronized(() async {
      _generation++;
      notice = null;
      await _writeSession({
        ..._tokens(data),
        'accountEmail': email.trim(),
        'accountNickname': nickname?.trim() ?? ''
      });
    });
    unawaited(sync());
  }

  Future<void> _clear({bool expired = false}) async {
    _generation++;
    _session = {};
    notice = expired ? _expired.message : null;
    _changed();
    await _secure.delete(key: _sessionKey);
  }

  void _checkSession(int generation) {
    if (!signedIn || generation != _generation) throw _expired;
  }

  // A rotating refresh token must be consumed once, even when several calls return 401.
  Future<Object?> _authorized(int generation, String path,
      {Map<String, dynamic>? body}) async {
    _checkSession(generation);
    final token = _session['accessToken']!;
    final refresh = _session['refreshToken'];
    try {
      final data = await _api.request(path, token: token, body: body);
      _checkSession(generation);
      return data;
    } on TripError catch (e) {
      if (e.status != 401) rethrow;
    }
    await _sessionLock.synchronized(() async {
      _checkSession(generation);
      if (_session['refreshToken'] != refresh) return;
      try {
        if (refresh == null || refresh.isEmpty) throw _expired;
        final data = await _api
            .request('/auth/refresh', body: {'refreshToken': refresh});
        await _writeSession({..._session, ..._tokens(data)});
      } catch (_) {
        await _clear(expired: true);
        throw _expired;
      }
    });
    _checkSession(generation);
    final retryBody = path == '/auth/logout'
        ? {'refreshToken': _session['refreshToken']}
        : body;
    try {
      final data = await _api.request(path,
          token: _session['accessToken'], body: retryBody);
      _checkSession(generation);
      return data;
    } on TripError catch (e) {
      if (e.status != 401) rethrow;
      await _sessionLock.synchronized(() async {
        if (generation == _generation) await _clear(expired: true);
      });
      throw _expired;
    }
  }

  Future<DailyStars> dailyStars({String? action, Map<String, dynamic>? body}) async {
    final game = Uri.encodeComponent(TripApi.gameCode);
    final path = '/games/$game/rewards${action == null ? '' : '/$action'}';
    final result = await _authorized(_generation, path, body: action == null ? null : body ?? {});
    if (result is! Map) throw const TripError('Could not load Stars.');
    return DailyStars.fromJson(result);
  }

  Future<void> signOut() async {
    final generation = _generation;
    try {
      await _authorized(generation, '/auth/logout',
          body: {'refreshToken': _session['refreshToken']});
    } on TripError {
      // Local sign-out must still work offline.
    } finally {
      await _sessionLock.synchronized(() async {
        if (generation == _generation) await _clear();
      });
    }
  }

  Future<void> sync() async {
    if (!signedIn) return;
    final generation = _generation;
    try {
      final data = await _authorized(generation, '/auth/me');
      if (data is! Map) throw const TripError('Could not read account.');
      await _sessionLock.synchronized(() async {
        _checkSession(generation);
        if (data['nickname'] is String) {
          await _writeSession(
              {..._session, 'accountNickname': data['nickname']});
        }
      });
      _checkSession(generation);
      final games = data['userGames'];
      notice = null;
      if (games is List) {
        for (final row in games.whereType<Map>()) {
          if (row['game']?['code'] != TripApi.gameCode) continue;
          _level = max(_level, (row['level'] as num?)?.toInt() ?? 1);
          _best = max(_best, (row['highScore'] as num?)?.toInt() ?? 0);
          await _persistProgress();
          break;
        }
      }
    } catch (_) {
      if (generation == _generation) {
        notice = 'Profile unavailable. Using progress on this device.';
      }
    }
    if (generation == _generation) await _flush();
    _changed();
  }

  Future<void> _persistProgress() => _progressLock.synchronized(() async {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setInt('${_prefix}bestScore', _best);
        await prefs.setInt('${_prefix}unlockedLevel', _level);
        _changed();
      });

  // Called on the one-way transition to a memory, never when reopening the page.
  Future<void> completedWish() async {
    _level++;
    _best++;
    final generation = _generation;
    try {
      await _persistProgress();
      if (signedIn && generation == _generation) await saveProgress();
    } catch (_) {
      if (generation == _generation) {
        notice = 'Progress is local. Tap Save progress to retry.';
        _changed();
      }
    }
  }

  Future<void> saveProgress() async {
    final generation = _generation;
    _checkSession(generation);
    await _progressLock.synchronized(() async {
      _saving = true;
      _changed();
      try {
        await _authorized(generation, '/scores', body: {
          'gameCode': TripApi.gameCode,
          'score': _best,
          'level': _level,
          'metadata': {'unlockedLevel': _level},
        });
        notice = null;
      } finally {
        _saving = false;
        _changed();
      }
    });
    if (generation == _generation) unawaited(_flush());
  }

  Future<void> _saveQueue() =>
      _secure.write(key: _queueKey, value: jsonEncode(_pending));

  Future<void> enqueuePurchase(
      {required String productId,
      required String transactionId,
      required String receipt,
      required String platform}) async {
    if (transactionId.trim().isEmpty || receipt.trim().isEmpty) return;
    final owner = signedIn ? email : null;
    await _queueLock.synchronized(() async {
      if (!_queueReady) {
        throw const TripError(
            'Purchase storage unavailable. Restart LifePages.');
      }
      if (_pending.any((p) => p['transactionId'] == transactionId)) return;
      _pending.add({
        'productId': productId,
        'transactionId': transactionId,
        'receipt': receipt,
        'platform': platform,
        if (owner != null) 'owner': owner
      });
      try {
        await _saveQueue();
      } catch (_) {
        _pending.removeLast();
        rethrow;
      }
      _changed();
    });
    if (signedIn) unawaited(_flush());
  }

  Future<void> _flush() => _sendLock.synchronized(() async {
        if (!signedIn || pendingCount == 0) return;
        final generation = _generation;
        try {
          // Bind guest receipts before the first attempt so retries cannot switch accounts.
          await _queueLock.synchronized(() async {
            _checkSession(generation);
            for (final item in _pending) {
              item['owner'] ??= email;
            }
            await _saveQueue();
          });
          final packs = await _api.activePacks();
          for (final item
              in _pending.where((p) => p['owner'] == email).toList()) {
            _checkSession(generation);
            if (!packs.contains(item['productId'])) break;
            try {
              await _authorized(generation, '/purchase/verify', body: {
                'gameCode': TripApi.gameCode,
                'productId': item['productId'],
                'transactionId': item['transactionId'],
                'platform': item['platform'],
                'receiptData': item['receipt'],
              });
            } on TripError catch (e) {
              if (!e.message.toLowerCase().contains('already')) rethrow;
            }
            await _queueLock.synchronized(() async {
              _pending.remove(item);
              await _saveQueue();
            });
          }
        } catch (_) {
          // Keep the failed purchase and everything after it for the next sync.
        } finally {
          _changed();
        }
      });

  @override
  void dispose() {
    _disposed = true;
    _api.close();
    super.dispose();
  }
}
