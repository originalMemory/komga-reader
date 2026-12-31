import 'package:material_ui/material_ui.dart';
import 'package:komga_reader/user/cubits/local_book_cubit.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:komga_reader/common/bloc/base_state.dart';
import 'package:komga_reader/common/helper/book_agent.dart';
import 'package:komga_reader/common/ui/page_state.dart';
import 'package:komga_reader/browse/cubits/home_cubit.dart';
import 'package:komga_reader/browse/pages/recommend_page.dart';
import 'package:komga_reader/common/global_constant.dart';
import 'package:komga_reader/common/db/drift_db.dart';

class AllRecommendationsPage extends StatefulWidget {
  const AllRecommendationsPage({super.key});

  static Widget create() {
    return BlocProvider(create: (_) => HomeCubit(), child: AllRecommendationsPage());
  }

  @override
  State<StatefulWidget> createState() => _AllRecommendationsPageState();
}

class _AllRecommendationsPageState extends CommonPageState<AllRecommendationsPage, HomeCubit> {
  @override
  void initState() {
    super.initState();
    _tryOpenFirstKeepReadingBook();
  }

  Future<void> _tryOpenFirstKeepReadingBook() async {
    if (!GlobalConstant.instance.autoOpenLastBook || !GlobalConstant.instance.isLogin) return;
    final lastRecord = await DriftDB.instance.readRecordDao.getLastRecord();
    if (lastRecord == null || !mounted) return;
    await BookAgent.instance.openReader(context, bookId: lastRecord.bookId, incognito: false);
  }

  @override
  Widget buildContent(BuildContext context, BaseState state) {
    if (state is! HomeLoaded) {
      return SizedBox.shrink();
    }
    RecommendPage page([LocalBookLoaded? downloads]) => RecommendPage(
      home: true,
      downloads: downloads,
      vos: state.recommendItemVos,
      onRefresh: () => cubit.refresh(showLoading: false),
    );
    if (!state.offline) return page();
    return ValueListenableBuilder(
      valueListenable: BookAgent.instance.downloadRevision,
      builder: (_, revision, _) => BlocProvider(
        key: ValueKey(revision),
        create: (_) => LocalBookCubit(cachedProgress: state.cachedProgress)..load(),
        child: BlocBuilder<LocalBookCubit, LocalBookLoaded>(builder: (_, local) => page(local)),
      ),
    );
  }
}
