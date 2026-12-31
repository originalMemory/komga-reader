import 'package:dio/dio.dart';
import 'package:komga_reader/common/global_constant.dart';
import 'package:cookie_jar/cookie_jar.dart';
import 'package:dio_cookie_manager/dio_cookie_manager.dart';

/// @author illusion
/// @createdOn 2020/12/27
class DioClient {
  static Dio? _dio;
  static CookieJar? _cookieJar;
  static const rememberMeCookieKey = 'rememberMeCookie';

  static String normalizeUrl(String baseUrl) {
    String normalizedUrl = baseUrl.trim();
    if (!normalizedUrl.startsWith('http://') && !normalizedUrl.startsWith('https://')) {
      normalizedUrl = 'http://$normalizedUrl';
    }
    if (normalizedUrl.endsWith('/')) {
      normalizedUrl = normalizedUrl.substring(0, normalizedUrl.length - 1);
    }
    return normalizedUrl;
  }

  static Dio get instance {
    _dio ??= _createDio();
    return _dio!;
  }

  static Dio _createDio() {
    final baseUrl = '${GlobalConstant.instance.loginInfo?.baseUrl ?? ''}/api/';
    final options = BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: const Duration(seconds: 30),
      receiveTimeout: const Duration(seconds: 30),
    );

    var dio = Dio(options);
    _cookieJar ??= CookieJar();
    final rememberMeCookieStr = GlobalConstant.instance.commonBox.get(rememberMeCookieKey) ?? '';
    final separator = rememberMeCookieStr.indexOf('=');
    if (separator > 0) {
      final cookie = Cookie(rememberMeCookieStr.substring(0, separator), rememberMeCookieStr.substring(separator + 1));
      _cookieJar!.saveFromResponse(Uri.parse(baseUrl), [cookie]);
    }
    dio.interceptors.add(CookieManager(_cookieJar!));

    return dio;
  }

  DioClient._();

  static void refresh() {
    _dio = _createDio();
  }

  static void updateCookie(CookieJar? cookieJar) {
    _cookieJar = cookieJar;
    _dio = null;
  }

  static void updateRememberMeCookie(String? rememberMeCookieStr) {
    if (rememberMeCookieStr == null) {
      GlobalConstant.instance.commonBox.delete(rememberMeCookieKey);
    } else {
      GlobalConstant.instance.commonBox.put(rememberMeCookieKey, rememberMeCookieStr);
    }
  }

  static Future<T> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    ProgressCallback? onReceiveProgress,
    required T Function(dynamic json) fromJson,
  }) async {
    final response = await instance.get(
      path,
      queryParameters: queryParameters,
      options: options,
      cancelToken: cancelToken,
      onReceiveProgress: onReceiveProgress,
    );
    return fromJson(response.data);
  }

  static Future<T> post<T>(
    String path, {
    data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    ProgressCallback? onSendProgress,
    ProgressCallback? onReceiveProgress,
    required T Function(dynamic json) fromJson,
  }) async {
    final response = await instance.post(
      path,
      data: data,
      queryParameters: queryParameters,
      options: options,
      cancelToken: cancelToken,
      onSendProgress: onSendProgress,
      onReceiveProgress: onReceiveProgress,
    );
    return fromJson(response.data);
  }

  static Future postNoResult(
    String path, {
    data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    ProgressCallback? onSendProgress,
    ProgressCallback? onReceiveProgress,
  }) async {
    await instance.post(
      path,
      data: data,
      queryParameters: queryParameters,
      options: options,
      cancelToken: cancelToken,
      onSendProgress: onSendProgress,
      onReceiveProgress: onReceiveProgress,
    );
  }

  static Future patchNoResult(
    String path, {
    data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    ProgressCallback? onSendProgress,
    ProgressCallback? onReceiveProgress,
  }) async {
    await instance.patch(
      path,
      data: data,
      queryParameters: queryParameters,
      options: options,
      cancelToken: cancelToken,
      onSendProgress: onSendProgress,
      onReceiveProgress: onReceiveProgress,
    );
  }

  static Future deleteNoResult(
    String path, {
    data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    await instance.delete(
      path,
      data: data,
      queryParameters: queryParameters,
      options: options,
      cancelToken: cancelToken,
    );
  }

}
