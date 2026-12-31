import 'package:komga_reader/common/db/local_reading.dart';
import 'package:komga_reader/common/platform_value.dart';
import 'dart:convert';
import 'dart:async';
import 'package:komga_reader/common/helper/komga_progress_reporter.dart';

import 'package:cookie_jar/cookie_jar.dart';
import 'package:dio/dio.dart';
import 'package:dio_cookie_manager/dio_cookie_manager.dart';
import 'package:komga_reader/common/db/drift_db.dart';
import 'package:komga_reader/common/dio_client.dart';
import 'package:komga_reader/common/global_constant.dart';
import 'package:komga_reader/common/file_utils.dart';
import 'package:komga_reader/common/helper/book_agent.dart';
import 'package:komga_reader/common/helper/event_util.dart';
import 'package:komga_reader/read/utils/reader_fonts.dart';
import 'package:komga_reader/user/models/komga_login_info.dart';
import 'package:komga_reader/user/models/komga_user.dart';

class LoginService {
  static Dio _createLoginDio(String baseUrl, String username, String password, CookieJar jar) {
    final options = BaseOptions(
      baseUrl: '$baseUrl/api/',
      connectTimeout: const Duration(seconds: 30),
      receiveTimeout: const Duration(seconds: 30),
      headers: {
        'Content-Type': 'application/json',
      },
    );

    final auth = base64Encode(utf8.encode('$username:$password'));
    options.headers['Authorization'] = 'Basic $auth';
    final dio = Dio(options);
    dio.interceptors.add(CookieManager(jar));
    return dio;
  }

  static Future<KomgaUser> login(String baseUrl, String username, String password, {bool rememberMe = true}) async {
    final normalizedUrl = DioClient.normalizeUrl(baseUrl);
    final jar = CookieJar();
    final dio = _createLoginDio(normalizedUrl, username, password, jar);

    try {
      final response = await dio.get('v2/users/me', queryParameters: { 'remember-me': rememberMe });
      if (response.statusCode == 200) {
        final userData = response.data as Map<String, dynamic>;
        final user = KomgaUser.fromJson(userData);

        final loginInfo = KomgaLoginInfo(baseUrl: normalizedUrl, username: username);

        GlobalConstant.instance.komgaUser = user;
        GlobalConstant.instance.loginInfo = loginInfo;
        DioClient.updateCookie(jar);

        if (rememberMe) {
          final setCookieHeaders = response.headers['set-cookie'];
          if (setCookieHeaders != null) {
            for (final setCookieHeader in setCookieHeaders) {
              final cookieStr = setCookieHeader.split(';').first;
              if (cookieStr.startsWith('komga-remember-me=')) {
                DioClient.updateRememberMeCookie(cookieStr);
                break;
              }
            }
          }
        }
        await DriftDB.reset();
        unawaited(KomgaProgressReporter.flushPending());
        EventUtil.fire(const KomgaLoginEvent());
        return user;
      } else {
        throw Exception('登录失败: ${response.statusCode}');
      }
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) {
        throw Exception('用户名或密码错误');
      } else if (e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.receiveTimeout) {
        throw Exception('连接超时，请检查网络和服务器地址');
      } else if (e.type == DioExceptionType.unknown) {
        throw Exception('无法连接到服务器，请检查服务器地址');
      } else {
        throw Exception('登录失败: ${e.message}');
      }
    } catch (e) {
      throw Exception('登录失败: $e');
    }
  }

  static Future<void> logout({bool clearAll = false}) async {
    try {
      await DioClient.postNoResult('logout');
    } on DioException {
      // 离线也要能清除本机数据。
      if (!clearAll) rethrow;
    }
    final global = GlobalConstant.instance;
    if (clearAll) {
      if (isDesktop) LocalReading.clear();
      await DriftDB.instance.clearAll();
      await FileUtils.clearLibraryFiles();
      await ReaderFonts.clearCopies();
      BookAgent.instance.clearCache();
      await global.commonBox.clear();
    } else {
      global.komgaUser = null;
      global.loginInfo = null;
      await global.commonBox.delete(GlobalConstant.homeRecommendationsKey);
      DioClient.updateRememberMeCookie(null);
    }
    DioClient.updateCookie(null);
    await DriftDB.reset();
  }
}
