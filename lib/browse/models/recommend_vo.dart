import 'package:equatable/equatable.dart';
import 'package:komga_reader/browse/views/common_card.dart';

enum RecommendType {
  keepReading('继续阅读'),
  onDeck('导航'),
  recentlyReleasedBooks('最近发布的图书'),
  recentlyAddedBooks('最近添加的图书'),
  recentlyAddedSeries('最近添加的系列'),
  recentlyUpdatedSeries('最近更新的系列'),
  recentlyReadBooks('最近阅读的图书');

  const RecommendType(this.title);
  final String title;

  bool get isSeries => this == recentlyAddedSeries || this == recentlyUpdatedSeries;
}

class RecommendItemVo extends Equatable {
  final RecommendType type;
  final List<CommonCardVo> cards;
  const RecommendItemVo({required this.type, required this.cards});

  @override
  List<Object?> get props => [type, cards];
}
