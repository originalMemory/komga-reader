import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:komga_reader/common/api/komga_repo.dart';
import 'package:komga_reader/common/dio_client.dart';
import 'package:komga_reader/common/global_constant.dart';
import 'package:komga_reader/user/models/komga_login_info.dart';

void main() {
  late Directory tempDir;

  setUpAll(() async {
    tempDir = await Directory.systemTemp.createTemp('komga_repo_test_');
    Hive.init(tempDir.path);
    await GlobalConstant.instance.setup();
    GlobalConstant.instance.loginInfo = const KomgaLoginInfo(
      baseUrl: 'http://localhost',
      username: 'tester',
    );
  });

  tearDownAll(() async {
    await Hive.close();
    await tempDir.delete(recursive: true);
  });

  test('markBookAsRead sends completed read-progress payload', () async {
    RequestOptions? capturedRequest;
    DioClient.refresh();
    DioClient.instance.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          capturedRequest = options;
          handler.resolve(Response(requestOptions: options, statusCode: 204));
        },
      ),
    );

    await KomgaRepo().markBookAsRead('book-id');

    expect(capturedRequest?.method, 'PATCH');
    expect(capturedRequest?.path, 'v1/books/book-id/read-progress');
    expect(capturedRequest?.data, {'completed': true});
  });

  test('searchSeries requests 50 results', () async {
    RequestOptions? capturedRequest;
    DioClient.refresh();
    DioClient.instance.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          capturedRequest = options;
          handler.resolve(Response(requestOptions: options, data: _emptyListJson(size: 50)));
        },
      ),
    );

    await KomgaRepo().searchSeries('keyword');

    expect(capturedRequest?.path, 'v1/series/list');
    expect(capturedRequest?.queryParameters['size'], 50);
  });

  test('searchBooks requests 50 results', () async {
    RequestOptions? capturedRequest;
    DioClient.refresh();
    DioClient.instance.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          capturedRequest = options;
          handler.resolve(Response(requestOptions: options, data: _emptyListJson(size: 50)));
        },
      ),
    );

    await KomgaRepo().searchBooks('keyword');

    expect(capturedRequest?.path, 'v1/books/list');
    expect(capturedRequest?.queryParameters['size'], 50);
  });
}

Map<String, dynamic> _emptyListJson({required int size}) {
  return {
    'content': [],
    'pageable': {
      'pageNumber': 0,
      'pageSize': size,
      'sort': {'empty': true, 'sorted': false, 'unsorted': true},
      'offset': 0,
      'paged': true,
      'unpaged': false,
    },
    'first': true,
    'last': true,
    'totalElements': 0,
    'totalPages': 0,
    'numberOfElements': 0,
    'empty': true,
    'sort': {'empty': true, 'sorted': false, 'unsorted': true},
    'size': size,
    'number': 0,
  };
}
