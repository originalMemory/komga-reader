import 'package:komga_reader/browse/models/filter_vo.dart';
import 'package:komga_reader/common/dio_client.dart';
import 'package:komga_reader/common/model/book.dart';
import 'package:komga_reader/common/model/book_positions.dart';
import 'package:komga_reader/common/model/book_progression.dart';
import 'package:komga_reader/common/model/book_pages.dart';
import 'package:komga_reader/common/model/epub_manifest.dart';
import 'package:komga_reader/browse/models/series.dart';
import 'package:komga_reader/browse/models/common_list.dart';
import 'package:komga_reader/browse/models/library.dart';
import 'package:komga_reader/browse/models/read_list.dart';
import 'package:komga_reader/browse/models/komga_collection.dart';
import 'package:dio/dio.dart';

/// @author wuhb
/// @createdOn 2025/11/19
/// Komga API 仓库类
class KomgaRepo {
  /// 获取图书的 positions
  /// [bookId] 图书 ID
  /// 返回 [BookPositions] 包含所有 positions 和总数
  Future<BookPositions> getBookPositions(String bookId, {CancelToken? cancelToken}) async {
    return await DioClient.get<BookPositions>(
      'v1/books/$bookId/positions',
      cancelToken: cancelToken,
      fromJson: (json) => BookPositions.fromJson(json as Map<String, dynamic>),
    );
  }

  /// 更新图书的阅读进度
  /// [bookId] 图书 ID
  /// [progression] 阅读进度数据
  Future<void> updateBookProgression(String bookId, BookProgression progression, {Dio? client}) async {
    await (client ?? DioClient.instance).put('v1/books/$bookId/progression', data: progression.toJson());
  }

  /// 更新图书的阅读进度（仅页码）
  /// [bookId] 图书 ID
  /// [page] 页码
  Future<void> updateBookReadProgress(String bookId, int page, {Dio? client}) async {
    await (client ?? DioClient.instance).patch('v1/books/$bookId/read-progress', data: {'page': page});
  }

  /// 将图书标记为已读
  Future<void> markBookAsRead(String bookId, {Dio? client}) async {
    await (client ?? DioClient.instance).patch('v1/books/$bookId/read-progress', data: {'completed': true});
  }

  /// 清除图书阅读进度（标为未读）
  Future<void> clearBookReadProgress(String bookId, {Dio? client}) async {
    await (client ?? DioClient.instance).delete('v1/books/$bookId/read-progress');
  }

  /// 获取图书的 manifest
  /// [bookId] 图书 ID
  /// 返回 [EpubManifest] 包含图书的 manifest
  Future<EpubManifest> getBookManifest(String bookId, {CancelToken? cancelToken}) async {
    return await DioClient.get<EpubManifest>(
      'v1/books/$bookId/manifest',
      cancelToken: cancelToken,
      fromJson: (json) => EpubManifest.fromJson(json as Map<String, dynamic>),
    );
  }

  /// 获取图书的页面列表
  /// [bookId] 图书 ID
  /// 返回 [List<BookPageInfo>] 包含所有页面信息
  Future<List<BookPageInfo>> getBookPages(String bookId, {CancelToken? cancelToken}) async {
    // v1/books/0KTJH7QXK1NH1/pages/14
    return await DioClient.get<List<BookPageInfo>>(
      'v1/books/$bookId/pages',
      cancelToken: cancelToken,
      fromJson: (json) => (json as List<dynamic>).map((e) => BookPageInfo.fromJson(e as Map<String, dynamic>)).toList(),
    );
  }

  Future<void> downloadManga(String id, String path, ProgressCallback progress, {CancelToken? cancelToken}) async {
    await DioClient.instance.download('v1/books/$id/file', path, onReceiveProgress: progress, cancelToken: cancelToken);
  }

  /// 获取图书的系列
  /// [seriesId] 系列 ID
  /// 返回 [Series] 包含系列信息
  Future<Series> getSeries(String seriesId) async {
    return await DioClient.get<Series>(
      'v1/series/$seriesId',
      fromJson: (json) => Series.fromJson(json as Map<String, dynamic>),
    );
  }

  /// PATCH 成功而回读失败时返回 null，避免提示用户重复提交。
  Future<Series?> updateSeriesStatus(String seriesId, SeriesStatus status, {required bool locked}) async {
    await DioClient.patchNoResult(
      'v1/series/$seriesId/metadata',
      data: {'status': status.value, 'statusLock': locked},
    );
    try {
      return await getSeries(seriesId);
    } catch (_) {
      return null;
    }
  }

  /// 下载图书文件
  /// [bookId] 图书 ID
  /// [onReceiveProgress] 下载进度回调
  /// 返回文件字节数据
  Future<List<int>> downloadBookFile(String bookId, {ProgressCallback? onReceiveProgress, CancelToken? cancelToken}) async {
    final response = await DioClient.instance.get<List<int>>(
      'v1/books/$bookId/file',
      options: Options(responseType: ResponseType.bytes),
      cancelToken: cancelToken,
      onReceiveProgress: onReceiveProgress,
    );
    if (response.data?.isEmpty ?? true) {
      throw Exception('下载失败：响应数据为空');
    }
    return response.data!;
  }

  /// 获取库列表
  /// 返回 [List<Library>] 包含所有库
  Future<List<Library>> getLibraries() async {
    return await DioClient.get<List<Library>>(
      'v1/libraries',
      fromJson: (json) => (json as List<dynamic>).map((e) => Library.fromJson(e as Map<String, dynamic>)).toList(),
    );
  }

  /// 获取图书列表
  /// [libraryIds] 库 ID 列表
  /// [additionalCondition] 额外的查询条件
  /// [sort] 排序方式
  /// [page] 页码（从0开始）
  /// [size] 每页大小
  /// 返回 [BookList] 包含图书列表
  Future<BookList> getBooksList({
    required List<String> libraryIds,
    List<Map<String, dynamic>>? additionalConditions,
    required String sort,
    int page = 0,
    int size = 20,
  }) async {
    final libraryCondition = {
      'anyOf': libraryIds
          .map((libraryId) => {
                'libraryId': {'operator': 'is', 'value': libraryId}
              })
          .toList(),
    };

    final condition = additionalConditions != null
        ? {
            'allOf': [
              libraryCondition,
              ...additionalConditions,
            ],
          }
        : {
            'allOf': [libraryCondition],
          };

    return await DioClient.post<BookList>(
      'v1/books/list',
      data: {'condition': condition},
      queryParameters: {'sort': sort, 'page': page, 'size': size},
      fromJson: (json) => CommonList<Book>.fromJson(json, contentFromJson: (json) => Book.fromJson(json)),
    );
  }

  /// 获取系列下的图书列表
  /// [seriesId] 系列 ID
  /// [page] 页码（从0开始）
  /// [size] 每页大小
  /// 返回 [BookList] 包含图书列表
  Future<BookList> getBooksBySeriesId({
    required String seriesId,
    CancelToken? cancelToken,
    int page = 0,
    int size = 20,
  }) async {
    final condition = {
      'allOf': [
        {
          'seriesId': {'operator': 'is', 'value': seriesId}
        },
      ],
    };

    return await DioClient.post<BookList>(
      'v1/books/list',
      data: {'condition': condition},
      cancelToken: cancelToken,
      queryParameters: {
        'sort': 'metadata.numberSort,asc',
        'page': page,
        'size': size,
      },
      fromJson: (json) => CommonList<Book>.fromJson(json, contentFromJson: (json) => Book.fromJson(json)),
    );
  }

  /// 获取继续阅读的图书列表
  /// [libraryIds] 库 ID 列表
  /// 返回 [BookList] 包含继续阅读的图书
  Future<BookList> getKeepReading(List<String> libraryIds) async {
    return await getBooksList(
      libraryIds: libraryIds,
      additionalConditions: [
        {
          'readStatus': {'operator': 'is', 'value': 'IN_PROGRESS'}
        }
      ],
      sort: 'readProgress.readDate,desc',
    );
  }

  /// 获取 On Deck 的图书列表
  /// [libraryIds] 库 ID 列表
  /// 返回 [BookList] 包含 On Deck 的图书
  Future<BookList> getOnDeck(List<String> libraryIds) async {
    return await DioClient.get<BookList>(
      'v1/books/ondeck',
      queryParameters: {'library_id': libraryIds},
      fromJson: (json) => CommonList<Book>.fromJson(json, contentFromJson: (json) => Book.fromJson(json)),
    );
  }

  /// 获取最近添加的系列列表
  /// [libraryIds] 库 ID 列表
  /// 返回 [SeriesList] 包含最近添加的系列
  Future<SeriesList> getRecentlyAddedSeries(List<String> libraryIds) async {
    return await DioClient.get<SeriesList>(
      'v1/series/new',
      queryParameters: {
        'library_id': libraryIds,
        'oneshot': false,
      },
      fromJson: (json) => CommonList<Series>.fromJson(json, contentFromJson: (json) => Series.fromJson(json)),
    );
  }

  /// 获取最新更新的系列列表
  /// [libraryIds] 库 ID 列表
  /// 返回 [SeriesList] 包含最新更新的系列
  Future<SeriesList> getRecentlyUpdatedSeries(List<String> libraryIds) async {
    return await DioClient.get<SeriesList>(
      'v1/series/updated',
      queryParameters: {
        'library_id': libraryIds,
        'oneshot': false,
      },
      fromJson: (json) => CommonList<Series>.fromJson(json, contentFromJson: (json) => Series.fromJson(json)),
    );
  }

  /// 获取最近发布的图书列表
  /// [libraryIds] 库 ID 列表
  /// 返回 [BookList] 包含最近发布的图书
  Future<BookList> getRecentlyReleasedBooks(List<String> libraryIds) async {
    final oneMonthAgo = DateTime.now().toUtc().subtract(const Duration(days: 30));
    return await getBooksList(
      libraryIds: libraryIds,
      additionalConditions: [
        {
          'releaseDate': {'operator': 'after', 'dateTime': oneMonthAgo.toIso8601String()}
        }
      ],
      sort: 'metadata.releaseDate,desc',
    );
  }

  /// 获取最近添加的图书列表
  /// [libraryIds] 库 ID 列表
  /// 返回 [BookList] 包含最近添加的图书
  Future<BookList> getRecentlyAddedBooks(List<String> libraryIds) async {
    return await getBooksList(
      libraryIds: libraryIds,
      sort: 'createdDate,desc',
    );
  }

  /// 获取最近阅读的图书列表
  /// [libraryIds] 库 ID 列表
  /// 返回 [BookList] 包含最近阅读的图书
  Future<BookList> getRecentlyReadBooks(List<String> libraryIds) async {
    return await getBooksList(
      libraryIds: libraryIds,
      additionalConditions: [
        {
          'readStatus': {'operator': 'is', 'value': 'READ'}
        }
      ],
      sort: 'readProgress.readDate,desc',
    );
  }

  /// 获取系列列表
  /// [libraryIds] 库 ID 列表
  /// [additionalCondition] 额外的查询条件
  /// [sort] 排序方式
  /// [page] 页码（从0开始）
  /// [size] 每页大小
  /// [fullTextSearch] 全文搜索关键词（可选）
  /// 返回 [SeriesList] 包含系列列表
  Future<SeriesList> getSeriesList({
    List<String>? libraryIds,
    List<Map<String, dynamic>>? additionalConditions,
    String? sort,
    int page = 0,
    int size = 20,
    String? fullTextSearch,
  }) async {
    final Map<String, dynamic> data = {};

    if (fullTextSearch != null) {
      data['fullTextSearch'] = fullTextSearch;
    }

    if (libraryIds != null || additionalConditions != null) {
      final List<Map<String, dynamic>> allOf = [];

      if (libraryIds != null && libraryIds.isNotEmpty) {
        final libraryCondition = {
          'anyOf': libraryIds
              .map((libraryId) => {
                    'libraryId': {'operator': 'is', 'value': libraryId}
                  })
              .toList(),
        };
        allOf.add(libraryCondition);
      }

      if (additionalConditions != null) {
        allOf.addAll(additionalConditions);
      }

      data['condition'] = {'allOf': allOf};
    }

    final Map<String, dynamic> queryParams = {
      'page': page,
      'size': size,
    };
    if (sort != null) {
      queryParams['sort'] = sort;
    }

    return await DioClient.post<SeriesList>(
      'v1/series/list',
      data: data,
      queryParameters: queryParams,
      fromJson: (json) => CommonList<Series>.fromJson(json, contentFromJson: (json) => Series.fromJson(json)),
    );
  }

  /// 搜索系列
  /// [keyword] 搜索关键词
  /// 返回 [SeriesList] 包含搜索结果
  Future<SeriesList> searchSeries(String keyword) async {
    return await getSeriesList(
      additionalConditions: [
        {
          'oneShot': {'operator': 'isFalse'}
        }
      ],
      fullTextSearch: keyword,
      size: 50,
    );
  }

  /// 搜索图书
  /// [keyword] 搜索关键词
  /// 返回 [BookList] 包含搜索结果
  Future<BookList> searchBooks(String keyword) async {
    return await DioClient.post<BookList>(
      'v1/books/list',
      data: {
        'fullTextSearch': keyword,
      },
      queryParameters: {'size': 50},
      fromJson: (json) => CommonList<Book>.fromJson(json, contentFromJson: (json) => Book.fromJson(json)),
    );
  }

  /// 获取图书
  /// [bookId] 图书 ID
  /// 返回 [Book] 包含图书信息
  Future<Book> getBook(String bookId, {Dio? client}) async {
    final response = await (client ?? DioClient.instance).get('v1/books/$bookId');
    return Book.fromJson(response.data as Map<String, dynamic>);
  }

  /// 404 表示已经到达边界。其他错误由调用方按场景处理。
  Future<Book?> getAdjacentBook(String bookId, {required bool forward, String? readListId}) async {
    final path = readListId == null ? 'v1/books' : 'v1/readlists/$readListId/books';
    try {
      return await DioClient.get<Book>(
        '$path/$bookId/${forward ? 'next' : 'previous'}',
        fromJson: (json) => Book.fromJson(json as Map<String, dynamic>),
      );
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) return null;
      rethrow;
    }
  }

  Future<List<String>> getGenres(String libraryId) => DioClient.get(
    'v2/genres',
    queryParameters: {'library_id': libraryId, 'unpaged': true},
    fromJson: (json) => (json['content'] as List).cast<String>(),
  );

  // 空列表表示不限制，null 表示没有系列符合风格条件。
  Future<List<Map<String, dynamic>>?> resolveFilter(
    FilterVo filterVo,
    String libraryId, {
    required bool genres,
    required bool books,
  }) async {
    final field = genres ? 'genre' : 'tag';
    final included = <Map<String, dynamic>>[];
    var conditions = <Map<String, dynamic>>[];
    for (final entry in filterVo.tagStates.entries) {
      if (entry.value == TagSelectionState.selected) {
        included.add({field: {'operator': 'is', 'value': entry.key}});
      } else if (entry.value == TagSelectionState.excluded) {
        conditions.add({field: {'operator': 'isNot', 'value': entry.key}});
      }
    }
    // 只有包含项受“任一/全部”控制，排除项始终逐个与其他条件取交集。
    if (included.isNotEmpty) conditions.add({filterVo.tagCombineType.name: included});
    if (genres && books && conditions.isNotEmpty) {
      final ids = await _getSeriesIdsByGenre(libraryId, conditions);
      if (ids.isEmpty) return null;
      conditions = [
        {
          'anyOf': [
            for (final id in ids) {'seriesId': {'operator': 'is', 'value': id}},
          ],
        },
      ];
    }

    final authorConditions = [
      for (final author in filterVo.selectedAuthors)
        {
          'author': {'operator': 'is', 'value': author.toJson()},
        },
    ];
    if (authorConditions.isNotEmpty) conditions.add({filterVo.authorCombineType.name: authorConditions});

    final readStatusConditions = <Map<String, dynamic>>[];
    for (final entry in filterVo.statusFilters.entries) {
      final condition = entry.key.condition(entry.value);
      if (condition == null) continue;
      if (entry.key.isReadStatusFilter() && entry.value == TagSelectionState.selected) {
        readStatusConditions.add(condition);
      } else {
        conditions.add(condition);
      }
    }
    if (readStatusConditions.isNotEmpty) conditions.add({CombineType.anyOf.name: readStatusConditions});
    return conditions;
  }

  // Komga 只支持在系列中筛选风格。
  Future<List<String>> _getSeriesIdsByGenre(String libraryId, List<Map<String, dynamic>> genres) => DioClient.post(
    'v1/series/list',
    queryParameters: {'unpaged': true},
    data: {
      'condition': {
        'allOf': [
          {'libraryId': {'operator': 'is', 'value': libraryId}},
          ...genres,
        ],
      },
    },
    fromJson: (json) => [for (final series in json['content'] as List) series['id'] as String],
  );

  /// 获取系列的标签列表
  /// [libraryId] 库 ID
  /// 返回 [List<String>] 包含所有标签
  Future<List<String>> getSeriesTags(String libraryId) async {
    return await DioClient.get<List<String>>(
      'v1/tags',
      queryParameters: {'library_id': libraryId},
      fromJson: (json) => (json as List<dynamic>).map((e) => e.toString()).toList(),
    );
  }

  /// 获取图书的标签列表
  /// [libraryId] 库 ID
  /// 返回 [List<String>] 包含所有标签
  Future<List<String>> getBookTags(String libraryId) async {
    return await DioClient.get<List<String>>(
      'v1/tags/book',
      queryParameters: {'library_id': libraryId},
      fromJson: (json) => (json as List<dynamic>).map((e) => e.toString()).toList(),
    );
  }

  Future<List<Author>> getAuthors(String libraryId) async {
    final authors = <Author>{};
    for (var page = 0; ; page++) {
      final result = await DioClient.get<CommonList<Author>>(
        'v2/authors',
        queryParameters: {'role': 'writer', 'library_id': libraryId, 'page': page, 'size': 500},
        fromJson: (json) => CommonList.fromJson(
          json as Map<String, dynamic>,
          contentFromJson: (item) => Author.fromJson(item as Map<String, dynamic>),
        ),
      );
      authors.addAll(result.content);
      if (result.last || result.content.isEmpty) return authors.toList();
    }
  }

  /// 获取图书关联的阅读列表
  /// [bookId] 图书 ID
  /// 返回 [List<ReadList>] 包含图书关联的所有阅读列表
  Future<List<ReadList>> getBookReadLists(String bookId) async {
    return await DioClient.get<List<ReadList>>(
      'v1/books/$bookId/readlists',
      fromJson: (json) => (json as List<dynamic>).map((e) => ReadList.fromJson(e as Map<String, dynamic>)).toList(),
    );
  }

  /// 获取阅读列表信息
  /// [readListId] 阅读列表 ID
  /// 返回 [ReadList] 包含阅读列表信息
  Future<ReadList> getReadList(String readListId) async {
    return await DioClient.get<ReadList>(
      'v1/readlists/$readListId',
      fromJson: (json) => ReadList.fromJson(json as Map<String, dynamic>),
    );
  }

  /// 更新阅读列表（与 OpenAPI PATCH 一致；服务端需 ADMIN 等写权限）
  Future<void> patchReadList({
    required String readListId,
    List<String>? bookIds,
    String? name,
    bool? ordered,
    String? summary,
  }) async {
    await DioClient.patchNoResult(
      'v1/readlists/$readListId',
      data: {
        'bookIds': ?bookIds,
        'name': ?name,
        'ordered': ?ordered,
        'summary': ?summary,
      },
    );
  }

  /// 删除阅读列表（DELETE `v1/readlists/:id`；服务端需 ADMIN 等写权限）
  Future<void> deleteReadList(String readListId) async {
    await DioClient.deleteNoResult('v1/readlists/$readListId');
  }

  /// 新建阅读列表（与 OpenAPI POST `v1/readlists` body 一致；服务端需 ADMIN 等写权限）
  Future<ReadList> createReadList({
    required List<String> bookIds,
    required String name,
    required bool ordered,
    required String summary,
  }) async {
    return await DioClient.post<ReadList>(
      'v1/readlists',
      data: {
        'bookIds': bookIds,
        'name': name,
        'ordered': ordered,
        'summary': summary,
      },
      fromJson: (json) => ReadList.fromJson(json as Map<String, dynamic>),
    );
  }

  /// 获取阅读列表的图书
  /// [readListId] 阅读列表 ID
  /// [page] 页码（从0开始）
  /// [size] 每页大小
  /// [unpaged] 是否不分页
  /// 返回 [BookList] 包含阅读列表中的所有图书
  Future<BookList> getReadListBooks(
    String readListId, {
    int page = 0,
    int size = 20,
    bool unpaged = false,
  }) async {
    return await DioClient.get<BookList>(
      'v1/readlists/$readListId/books',
      queryParameters: {
        'page': page,
        'size': size,
        'unpaged': unpaged,
      },
      fromJson: (json) => CommonList<Book>.fromJson(json, contentFromJson: (json) => Book.fromJson(json)),
    );
  }

  /// 获取收藏列表（`GET v1/collections`；Query 与官方 OpenAPI 一致）
  /// [libraryIds] 库 ID 列表（与 `getReadListsList` 相同传参方式）
  Future<CommonList<KomgaCollection>> getCollectionsList({
    List<String> libraryIds = const [],
    int page = 0,
    int size = 20,
    bool unpaged = false,
    String? search,
  }) async {
    return await DioClient.get<CommonList<KomgaCollection>>(
      'v1/collections',
      queryParameters: {
        if (libraryIds.isNotEmpty) 'library_id': libraryIds,
        'page': page,
        'size': size,
        'unpaged': unpaged,
        if (search != null && search.isNotEmpty) 'search': search,
      },
      fromJson: (json) => CommonList<KomgaCollection>.fromJson(
        json as Map<String, dynamic>,
        contentFromJson: (json) => KomgaCollection.fromJson(json as Map<String, dynamic>),
      ),
    );
  }

  /// 获取单条收藏详情（`GET v1/collections/:id`）
  Future<KomgaCollection> getCollection(String collectionId) async {
    return await DioClient.get<KomgaCollection>(
      'v1/collections/$collectionId',
      fromJson: (json) => KomgaCollection.fromJson(json as Map<String, dynamic>),
    );
  }

  /// 列出包含该系列的收藏（`GET v1/series/:seriesId/collections`，见 Komga OpenAPI）
  Future<List<KomgaCollection>> getSeriesCollections(String seriesId) async {
    return await DioClient.get<List<KomgaCollection>>(
      'v1/series/$seriesId/collections',
      fromJson: (json) => (json as List<dynamic>)
          .map((e) => KomgaCollection.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  /// 更新收藏（`PATCH v1/collections/:id`；204 无 body；需 ADMIN）
  Future<void> patchCollection({
    required String collectionId,
    List<String>? seriesIds,
    String? name,
    bool? ordered,
  }) async {
    await DioClient.patchNoResult(
      'v1/collections/$collectionId',
      data: {
        'seriesIds': ?seriesIds,
        'name': ?name,
        'ordered': ?ordered,
      },
    );
  }

  /// 删除收藏（`DELETE v1/collections/:id`；需 ADMIN）
  Future<void> deleteCollection(String collectionId) async {
    await DioClient.deleteNoResult('v1/collections/$collectionId');
  }

  /// 新建收藏（`POST v1/collections`；body：`name`、`ordered`、`seriesIds`；需 ADMIN）
  Future<KomgaCollection> createCollection({
    required List<String> seriesIds,
    required String name,
    required bool ordered,
  }) async {
    return await DioClient.post<KomgaCollection>(
      'v1/collections',
      data: {
        'seriesIds': seriesIds,
        'name': name,
        'ordered': ordered,
      },
      fromJson: (json) => KomgaCollection.fromJson(json as Map<String, dynamic>),
    );
  }

  /// 获取阅读列表列表
  /// [libraryIds] 库 ID 列表
  /// [page] 页码（从0开始）
  /// [size] 每页大小
  /// 返回 [CommonList<ReadList>] 包含阅读列表列表
  Future<CommonList<ReadList>> getReadListsList({
    List<String> libraryIds = const [],
    int page = 0,
    int size = 20,
    bool unpaged = false,
  }) async {
    return await DioClient.get<CommonList<ReadList>>(
      'v1/readlists',
      queryParameters: {
        if (libraryIds.isNotEmpty) 'library_id': libraryIds,
        'page': page,
        'size': size,
        'unpaged': unpaged,
      },
      fromJson: (json) => CommonList<ReadList>.fromJson(
        json,
        contentFromJson: (json) => ReadList.fromJson(json as Map<String, dynamic>),
      ),
    );
  }
}
