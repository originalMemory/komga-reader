import 'package:komga_reader/common/ui/landscape.dart';
import 'package:komga_reader/common/ui/mobile_navigation.dart';
import 'package:komga_reader/common/ui/side_navigation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:komga_reader/common/ui/page_state.dart';
import 'package:komga_reader/browse/pages/all_recommendations_page.dart';
import 'package:komga_reader/browse/pages/library_page.dart';
import 'package:komga_reader/browse/pages/search_page.dart';
import 'package:komga_reader/user/pages/footprints_page.dart';
import 'package:komga_reader/user/pages/settings_page.dart';

class DesktopMyHomePage extends StatefulWidget {
  const DesktopMyHomePage({super.key});

  @override
  State<DesktopMyHomePage> createState() => _DesktopMyHomePageState();
}

class _DesktopMyHomePageState extends PageState<DesktopMyHomePage> {
  int _selected = 0;
  final _pages = <AppTab, Widget>{AppTab.recommendations: AllRecommendationsPage.create()};

  final _searchFocus = FocusNode();
  bool _searching = false;

  @override
  void dispose() {
    _searchFocus.dispose();
    super.dispose();
  }

  void _search() {
    setState(() => _searching = true);
    _searchFocus.requestFocus();
  }

  void _back() => setState(() => _searching = false);

  void _select(int index) {
    final page = AppTab.values[index];
    setState(() {
      _searching = false;
      _selected = index;
      _pages[page] ??= switch (page) {
        AppTab.recommendations => AllRecommendationsPage.create(),
        AppTab.library => LibraryPage.create(),
        AppTab.footprints => const FootprintsPage(),
        AppTab.settings => const SettingsPage(),
      };
    });
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 1060;
    final mac = Theme.of(context).platform == TargetPlatform.macOS;
    final active = _searching ? AppTab.values.length : _selected;
    return NavigationBackdrop(
      scene: _searching ? Ornament.search : AppTab.values[_selected].ornament,
      child: CallbackShortcuts(
        bindings: {
          SingleActivator(LogicalKeyboardKey.keyK, control: !mac, meta: mac): _search,
          if (_searching) const SingleActivator(LogicalKeyboardKey.escape): _back,
          for (final page in AppTab.values)
            SingleActivator(page.key, control: !mac, meta: mac): () => _select(page.index),
        },
        child: FocusScope(
          autofocus: true,
          child: Scaffold(
            body: Row(
              children: [
                SideNavigation(selected: active, wide: wide, onSelect: _select, onSearch: _search),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.all(wide ? 16 : 4),
                    child: TabPages(
                      index: active,
                      children: [
                        for (final page in AppTab.values) _pages[page] ?? const SizedBox.shrink(),
                        if (_searching) SearchPage.create(focusNode: _searchFocus, onBack: _back),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
