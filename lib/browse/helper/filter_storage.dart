import 'package:komga_reader/browse/models/filter_vo.dart';
import 'package:komga_reader/browse/models/sort_field.dart';
import 'package:komga_reader/common/global_constant.dart';
import 'package:komga_reader/common/model/book.dart';

class FilterStorage {
  FilterStorage._();

  static bool usesGenres(String libraryId) =>
      GlobalConstant.instance.libraries.any((library) => library.id == libraryId && library.scanEpub && !library.scanCbx);

  static String key({required String libraryId, required String contentType}) {
    final userId = GlobalConstant.instance.komgaUser?.id ?? 'anonymous';
    return 'libraryFilter:${GlobalConstant.instance.baseUrl}:$userId:$contentType:$libraryId';
  }

  static Map<String, dynamic>? _read({required String libraryId, required String contentType}) {
    final value = GlobalConstant.instance.commonBox.get(key(libraryId: libraryId, contentType: contentType));
    return value is Map ? Map<String, dynamic>.from(value) : null;
  }

  static FilterVo restore(String libraryId, String contentType, List<SortField> fields) {
    final saved = _read(libraryId: libraryId, contentType: contentType);
    var sortInfo = SortInfo(direction: SortDirection.desc, fields: fields, curFieldIndex: 0);
    if (saved == null) return FilterVo(sortInfo: sortInfo, tagStates: {});
    final sort = saved['sortInfo'];
    if (sort is Map) {
      final index = sortInfo.fields.indexWhere((field) => field.value == sort['field']);
      sortInfo = sortInfo.copyWith(
        curFieldIndex: index < 0 ? 0 : index,
        direction: sort['direction'] == SortDirection.asc.value ? SortDirection.asc : SortDirection.desc,
      );
    }
    final tagStates = <String, TagSelectionState>{};
    final savedTags = saved[usesGenres(libraryId) ? 'genreStates' : 'tagStates'];
    if (savedTags is Map) {
      for (final entry in savedTags.entries) {
        final state = TagSelectionState.values.firstWhere(
          (item) => item.name == entry.value,
          orElse: () => TagSelectionState.unselected,
        );
        tagStates[entry.key.toString()] = state;
      }
    }
    final selectedAuthors = <Author>[];
    final savedAuthors = saved['selectedAuthors'];
    if (savedAuthors is List) {
      for (final author in savedAuthors) {
        if (author is Map) selectedAuthors.add(Author.fromJson(Map<String, dynamic>.from(author)));
      }
    }
    final statusFilters = <StatusFilterType, TagSelectionState>{};
    final savedStatuses = saved['statusFilters'];
    if (savedStatuses is Map) {
      for (final entry in savedStatuses.entries) {
        final type = StatusFilterType.values.where((item) => item.name == entry.key).firstOrNull;
        final state = TagSelectionState.values.where((item) => item.name == entry.value).firstOrNull;
        if (type != null && state != null) statusFilters[type] = state;
      }
    }
    return FilterVo(
      sortInfo: sortInfo,
      tagStates: tagStates,
      selectedAuthors: selectedAuthors,
      tagCombineType: saved['tagCombineType'] == CombineType.allOf.name ? CombineType.allOf : CombineType.anyOf,
      authorCombineType: saved['authorCombineType'] == CombineType.allOf.name ? CombineType.allOf : CombineType.anyOf,
      statusFilters: statusFilters,
    );
  }
}
