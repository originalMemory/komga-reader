part of 'home_cubit.dart';

class HomeLoaded extends CommonLoaded {
  final List<RecommendItemVo> recommendItemVos;

  final bool offline;

  HomeLoaded({required this.recommendItemVos, this.offline = false});

  Map<String, ReadProgress> get cachedProgress {
    final result = <String, ReadProgress>{};
    for (final section in recommendItemVos) {
      for (final card in section.cards) {
        if (card.data case Book(:final id, readProgress: final progress?)) {
          final previous = result[id];
          if (previous == null || progress.readDate.isAfter(previous.readDate)) result[id] = progress;
        }
      }
    }
    return result;
  }

  @override
  List<Object?> get props => [recommendItemVos, Object()];
}
