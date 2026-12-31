import 'package:komga_reader/browse/models/common_list.dart';
import 'package:komga_reader/browse/models/recommend_vo.dart';
import 'package:komga_reader/browse/views/common_card.dart';
import 'package:komga_reader/common/api/komga_repo.dart';
import 'package:komga_reader/common/helper/event_util.dart';

Future<List<RecommendItemVo>> loadRecommendations(
  List<String> libraryIds, {
  List<RecommendItemVo> previous = const [],
  BookPageDisposedEvent? reading,
}) {
  final repo = KomgaRepo();
  Future<List<CommonCardVo>> books(Future<BookList> request) async =>
      CommonCardVo.fromBooks((await request).content);
  Future<List<CommonCardVo>> series(Future<SeriesList> request) async =>
      (await request).content.map(CommonCardVo.fromSeries).toList();

  return Future.wait(
    RecommendType.values.map((type) async {
      // 阅读只改变三个栏目的排序，其余栏目仅替换命中的书卡或系列卡。
      if (reading != null &&
          previous.isNotEmpty &&
          type != RecommendType.keepReading &&
          type != RecommendType.onDeck &&
          type != RecommendType.recentlyReadBooks) {
        final section = previous.firstWhere((item) => item.type == type);
        final id = type.isSeries ? reading.book.seriesId : reading.bookId;
        final index = section.cards.indexWhere((card) => card.id == id);
        if (index < 0) return section;
        try {
          final card = type.isSeries
              ? CommonCardVo.fromSeries(await reading.updatedSeries)
              : CommonCardVo.fromBook(await reading.updatedBook, progress: reading.progress);
          return RecommendItemVo(type: type, cards: [...section.cards]..[index] = card);
        } catch (_) {
          return section;
        }
      }
      final cards = await switch (type) {
        RecommendType.keepReading => books(repo.getKeepReading(libraryIds)),
        RecommendType.onDeck => books(repo.getOnDeck(libraryIds)),
        RecommendType.recentlyReleasedBooks => books(repo.getRecentlyReleasedBooks(libraryIds)),
        RecommendType.recentlyAddedBooks => books(repo.getRecentlyAddedBooks(libraryIds)),
        RecommendType.recentlyAddedSeries => series(repo.getRecentlyAddedSeries(libraryIds)),
        RecommendType.recentlyUpdatedSeries => series(repo.getRecentlyUpdatedSeries(libraryIds)),
        RecommendType.recentlyReadBooks => books(repo.getRecentlyReadBooks(libraryIds)),
      };
      return RecommendItemVo(type: type, cards: cards);
    }),
  );
}
