import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:komga_reader/common/api/komga_repo.dart';
import 'package:komga_reader/common/dio_client.dart';
import 'package:komga_reader/common/global_constant.dart';
import 'package:komga_reader/common/model/book_progression.dart';

/// 每个账号、图书只保留最新位置；同一本书的补报和手动状态修改串行。
abstract final class KomgaProgressReporter {
  static final _flights = <String, Future<void>>{};
  static String? get _account {
    final global = GlobalConstant.instance;
    return global.isLogin && global.komgaUser != null ? global.accountKey : null;
  }

  static Future<({Future<void> attempted})> enqueue({
    required String bookId,
    required Map<String, dynamic> data,
    required DateTime endedAt,
  }) async {
    final account = _account;
    if (account == null) return (attempted: Future<void>.value());
    final key = 'komgaProgress:$account:$bookId';
    final snapshot = jsonEncode({
      'bookId': bookId,
      'data': {...data, if (data.containsKey('locator')) 'modified': endedAt.toUtc().toIso8601String()},
      'endedAt': endedAt.toUtc().toIso8601String(),
    });
    await GlobalConstant.instance.commonBox.put(key, snapshot);
    // 调用方等到这里即可关闭窗口，网络尝试通过 attempted 单独观察。
    return (attempted: _schedule(key, account, (client) => _attempt(key, client, account, direct: snapshot)));
  }

  static Future<void> flushPending() async {
    final account = _account;
    if (account == null) return;
    final prefix = 'komgaProgress:$account:';
    final keys = GlobalConstant.instance.commonBox.keys.whereType<String>().where((key) => key.startsWith(prefix)).toList();
    await Future.wait(keys.map((key) => _schedule(key, account, (client) => _attempt(key, client, account))));
  }

  static Future<void> manualSetRead(String bookId, bool completed) async {
    final account = _account;
    if (account == null) return;
    final key = 'komgaProgress:$account:$bookId';
    final box = GlobalConstant.instance.commonBox;
    final old = box.get(key);
    await _schedule(key, account, (client) async {
      final repo = KomgaRepo();
      if (completed) {
        await repo.markBookAsRead(bookId, client: client);
      } else {
        await repo.clearBookReadProgress(bookId, client: client);
      }
      if (_current(account, client) && box.get(key) == old) await box.delete(key);
    });
  }

  static bool _current(String account, Dio client) => _account == account && identical(client, DioClient.instance);

  static Future<void> _schedule(String key, String account, Future<void> Function(Dio) operation) {
    final client = DioClient.instance;
    final previous = _flights[key] ?? Future<void>.value();
    final result = previous.catchError((Object _) {}).then((_) async {
      if (_current(account, client)) await operation(client);
    });
    _flights[key] = result;
    // 不返回这条清理链，避免手动操作失败产生额外未处理异常。
    result.then((_) => _clearFlight(key, result), onError: (Object _) => _clearFlight(key, result));
    return result;
  }

  static void _clearFlight(String key, Future<void> result) {
    if (identical(_flights[key], result)) _flights.remove(key);
  }

  static Future<void> _attempt(String key, Dio client, String account, {String? direct}) async {
    final box = GlobalConstant.instance.commonBox;
    final snapshot = box.get(key) as String?;
    if (snapshot == null || (direct != null && snapshot != direct)) return;
    try {
      final pending = jsonDecode(snapshot) as Map<String, dynamic>;
      final id = pending['bookId'] as String;
      final data = pending['data'] as Map<String, dynamic>;
      final repo = KomgaRepo();
      var send = true;
      if (direct == null) {
        final remote = (await repo.getBook(id, client: client)).readProgress;
        if (!_current(account, client) || box.get(key) != snapshot) return;
        final localPage = data['page'] ?? (data['locator'] as Map?)?['locations']?['position'];
        final same = data['completed'] == true
            ? remote?.completed == true
            : remote != null && !remote.completed && remote.page == localPage;
        send = !same && !(remote?.readDate.isAfter(DateTime.parse(pending['endedAt'] as String)) ?? false);
      }
      if (send) {
        if (data['completed'] == true) {
          await repo.markBookAsRead(id, client: client);
        } else if (data.containsKey('locator')) {
          await repo.updateBookProgression(id, BookProgression.fromJson(data), client: client);
        } else {
          await repo.updateBookReadProgress(id, data['page'] as int, client: client);
        }
      }
      if (_current(account, client) && box.get(key) == snapshot) await box.delete(key);
    } catch (e) {
      if (kDebugMode) debugPrint('Komga 进度补报失败，保留本地待报: $e');
    }
  }
}
