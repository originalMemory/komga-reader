import 'package:komga_reader/common/ui/compact_search_field.dart';
import 'package:komga_reader/common/ui/loading_view.dart';
import 'package:komga_reader/common/ui/error_view.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:komga_reader/common/ui/title_bar.dart';
import 'package:komga_reader/browse/cubits/search_cubit.dart';
import 'package:komga_reader/common/extension/widget_extension.dart';
import 'package:komga_reader/browse/views/book_display_view.dart';
import 'package:komga_reader/common/platform_value.dart';
import 'package:komga_reader/common/ui/page_state.dart';

class SearchPage extends StatefulWidget {
  final FocusNode? focusNode;
  final VoidCallback? onBack;
  const SearchPage({super.key, this.focusNode, this.onBack});

  static Widget create({FocusNode? focusNode, VoidCallback? onBack}) {
    return BlocProvider(create: (_) => SearchCubit(), child: SearchPage(focusNode: focusNode, onBack: onBack));
  }

  @override
  State<StatefulWidget> createState() => _SearchPageState();
}

class _SearchPageState extends PageState<SearchPage> {
  final TextEditingController _searchController = TextEditingController();
  SearchCubit get _searchCubit => context.read<SearchCubit>();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SearchCubit, SearchLoaded>(builder: buildContent);
  }

  Widget buildContent(BuildContext context, SearchLoaded state) {
    final size = MediaQuery.sizeOf(context);
    final wide = isDesktop ? size.width >= 980 : isTablet(size) && size.width >= 900;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: wide ? 1100 : 720),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 14, 18, 0),
                child: Flex(
                  direction: wide ? Axis.horizontal : Axis.vertical,
                  crossAxisAlignment: wide ? CrossAxisAlignment.center : CrossAxisAlignment.start,
                  children: [
                    Flexible(
                      flex: wide ? 1 : 0,
                      child: Row(
                        children: [
                          TitleBar.backButton(context, widget.onBack ?? () => context.pop()),
                          const SizedBox(width: 8),
                          Expanded(
                            child: CompactSearchField(
                              focusNode: widget.focusNode,
                              autofocus: widget.focusNode == null,
                              controller: _searchController,
                              hint: '搜索书名或系列',
                              onChanged: _searchCubit.updateKeyword,
                              onSubmitted: (_) => _searchCubit.submit(),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (wide) const SizedBox(width: 20),
                    Row(
                      spacing: 10,
                      children: [
                        FilterChip(
                          label: const Text('系列'),
                          selected: state.searchSeries,
                          onSelected: state.searchBooks ? _searchCubit.updateSearchSeries : null,
                        ),
                        FilterChip(
                          label: const Text('图书'),
                          selected: state.searchBooks,
                          onSelected: state.searchSeries ? _searchCubit.updateSearchBooks : null,
                        ),
                      ],
                    ).paddingSymmetric(vertical: 6),
                  ],
                ),
              ),
            ),
            _buildSearchResults(state).expanded(),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchResults(SearchLoaded state) {
    if (state.keyword.isEmpty) {
      final history = _searchCubit.history;
      if (history.isEmpty) {
        return const CommonEmptyView(hintText: '输入关键词，在书库中查找', search: true);
      }
      return Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 6, 18, 24),
            children: [
              Row(
                children: [
                  const Icon(Icons.history_rounded, size: 19),
                  const SizedBox(width: 6),
                  const Text('最近搜索', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                  const Spacer(),
                  TextButton(onPressed: () => setState(() => _searchCubit.removeHistory()), child: const Text('清空')),
                ],
              ),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  for (final word in history)
                    InputChip(
                      label: Text(word, overflow: TextOverflow.ellipsis),
                      side: BorderSide(color: colorScheme.outlineVariant),
                      deleteIcon: const Icon(Icons.close_rounded, size: 15),
                      onDeleted: () => setState(() => _searchCubit.removeHistory(word)),
                      onPressed: () {
                        FocusScope.of(context).unfocus();
                        _searchController.value = TextEditingValue(
                          text: word,
                          selection: TextSelection.collapsed(offset: word.length),
                        );
                        _searchCubit.updateKeyword(word, immediate: true);
                      },
                    ),
                ],
              ),
            ],
          ),
        ),
      );
    }

    if (state.status == SearchStatus.loading) return const PageLoadingView();
    if (state.status == SearchStatus.failed) return CommonErrorView(onTap: _searchCubit.search);
    final waiting = state.status == SearchStatus.waiting;
    if (state.searchVos.isEmpty) {
      return waiting ? const SizedBox.shrink() : const CommonEmptyView(hintText: '暂无搜索结果', search: true);
    }
    return ExcludeFocus(
      excluding: waiting,
      child: ExcludeSemantics(
        excluding: waiting,
        child: IgnorePointer(
          ignoring: waiting,
          child: BookDisplayView(key: ObjectKey(state.searchVos), cards: state.searchVos),
        ),
      ),
    );
  }
}
