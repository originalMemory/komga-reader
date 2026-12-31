import 'package:equatable/equatable.dart';
import 'package:komga_reader/browse/models/sort_field.dart';
import 'package:komga_reader/common/extension/extension.dart';
import 'package:komga_reader/common/model/book.dart';

/// @author wuhb
/// @createdOn 2025/11/27
/// 排序信息
class SortInfo extends Equatable {
  final SortDirection direction;
  final List<SortField> fields;
  final int curFieldIndex;

  const SortInfo({required this.direction, required this.fields, required this.curFieldIndex});

  SortInfo copyWith({SortDirection? direction, List<SortField>? fields, int? curFieldIndex}) {
    return SortInfo(
      direction: direction ?? this.direction,
      fields: fields ?? this.fields,
      curFieldIndex: curFieldIndex ?? this.curFieldIndex,
    );
  }

  String toSortString() {
    if (fields.isEmpty) {
      return '';
    }
    return '${fields[curFieldIndex].value},${direction.value}';
  }

  bool changed() {
    return direction != SortDirection.desc || curFieldIndex != 0;
  }

  bool isReadingDateSort() {
    return fields.safeValue(curFieldIndex)?.value.contains('readDate') ?? false;
  }

  @override
  List<Object?> get props => [direction, fields, curFieldIndex];
}

/// @author wuhb
/// @createdOn 2025/11/27
/// 标签选择状态
enum TagSelectionState {
  unselected, // 未选中
  selected, // 选中
  excluded, // 反选（排除）
}

/// @author wuhb
/// @createdOn 2025/11/27
/// 组合类型
enum CombineType {
  anyOf, // 任何（满足任一条件）
  allOf, // 全部（满足所有条件）
}

/// 状态筛选项枚举
enum StatusFilterType {
  unread('未读', 'readStatus'),
  inProgress('继续阅读', 'readStatus'),
  read('已读', 'readStatus'),
  complete('完结', 'complete'),
  oneShot('单行本', 'oneShot'),
  deleted('不可用', 'deleted');

  final String label;
  final String apiKey;
  const StatusFilterType(this.label, this.apiKey);

  Map<String, dynamic>? condition(TagSelectionState state) {
    if (state == TagSelectionState.unselected) return null;
    final selected = state == TagSelectionState.selected;
    final readStatusOperator = selected ? 'is' : 'isNot';
    final otherOperator = selected ? 'isTrue' : 'isFalse';
    switch (this) {
      case StatusFilterType.unread:
        return {
          apiKey: {'operator': readStatusOperator, 'value': 'UNREAD'},
        };
      case StatusFilterType.inProgress:
        return {
          apiKey: {'operator': readStatusOperator, 'value': 'IN_PROGRESS'},
        };
      case StatusFilterType.read:
        return {
          apiKey: {'operator': readStatusOperator, 'value': 'READ'},
        };
      case StatusFilterType.complete:
        return {
          apiKey: {'operator': otherOperator},
        };
      case StatusFilterType.oneShot:
        return {
          apiKey: {'operator': otherOperator},
        };
      case StatusFilterType.deleted:
        return {
          apiKey: {'operator': otherOperator},
        };
    }
  }

  bool isReadStatusFilter() {
    switch (this) {
      case StatusFilterType.unread:
      case StatusFilterType.inProgress:
      case StatusFilterType.read:
        return true;
      default:
        return false;
    }
  }

  static List<StatusFilterType> seriesTypes() => StatusFilterType.values;

  static List<StatusFilterType> bookTypes() {
    return StatusFilterType.values.where((type) => type != StatusFilterType.complete).toList();
  }
}

/// @author wuhb
/// @createdOn 2025/11/27
/// 筛选数据
class FilterVo extends Equatable {
  final SortInfo sortInfo;
  final Map<String, TagSelectionState> tagStates;
  final List<Author> selectedAuthors;
  final CombineType tagCombineType;
  final CombineType authorCombineType;
  final Map<StatusFilterType, TagSelectionState> statusFilters;

  const FilterVo({
    required this.sortInfo,
    required this.tagStates,
    this.selectedAuthors = const [],
    this.tagCombineType = CombineType.anyOf,
    this.authorCombineType = CombineType.anyOf,
    this.statusFilters = const {},
  });

  FilterVo copyWith({
    SortInfo? sortInfo,
    Map<String, TagSelectionState>? tagStates,
    List<Author>? selectedAuthors,
    CombineType? tagCombineType,
    CombineType? authorCombineType,
    Map<StatusFilterType, TagSelectionState>? statusFilters,
  }) {
    return FilterVo(
      sortInfo: sortInfo ?? this.sortInfo,
      tagStates: tagStates ?? this.tagStates,
      selectedAuthors: selectedAuthors ?? this.selectedAuthors,
      tagCombineType: tagCombineType ?? this.tagCombineType,
      authorCombineType: authorCombineType ?? this.authorCombineType,
      statusFilters: statusFilters ?? this.statusFilters,
    );
  }

  @override
  List<Object?> get props => [sortInfo, tagStates, selectedAuthors, tagCombineType, authorCombineType, statusFilters];

  bool changed() {
    return sortInfo.changed() ||
        tagStates.values.any((state) => state != TagSelectionState.unselected) ||
        selectedAuthors.isNotEmpty ||
        statusFilters.values.any((state) => state != TagSelectionState.unselected);
  }
}
