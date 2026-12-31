import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:komga_reader/common/ui/landscape.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:komga_reader/common/bloc/base_state.dart';
import 'package:komga_reader/common/helper/event_util.dart';
import 'package:komga_reader/common/ui/app_lifecycle.dart';
import 'package:komga_reader/common/ui/error_view.dart';
import 'package:komga_reader/common/ui/loading_view.dart';
import 'package:komga_reader/common/platform_value.dart';

/// @author wuhoubo
/// @createdOn 2021/04/13

/// 页面级别的基础 state
///
/// 统一管理页面生命周期和事件订阅。
abstract class PageState<T extends StatefulWidget> extends State<T> with WidgetsBindingObserver, AppLifecycle {
  final List<StreamSubscription> _subscriptions = [];

  ThemeData get theme => Theme.of(context);

  ColorScheme get colorScheme => theme.colorScheme;

  void listenEvent<E extends IEvent>(Function(E) onData) {
    _subscriptions.add(EventUtil.listen<E>(onData: onData));
  }

  @override
  void dispose() {
    for (var element in _subscriptions) {
      element.cancel();
    }
    super.dispose();
  }
}

abstract class CommonPageState<T extends StatefulWidget, C extends CommonCubit> extends PageState<T>
    with AutomaticKeepAliveClientMixin {
  bool useSafeArea = true;
  bool resizeToAvoidBottomInset = false;

  C get cubit => BlocProvider.of(context);

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) cubit.load();
    });
  }

  Widget? buildBgView(BuildContext context, BaseState state) => null;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return BlocConsumer<C, BaseState>(
      listener: listener,
      builder: (context, state) {
        Widget widget;
        if (state is Loading) {
          widget = const PageLoadingView();
        } else if (state is CommonEmpty) {
          widget = CommonEmptyView(hintText: state.hintText);
        } else if (state is Loaded) {
          widget = buildContent(context, state);
        } else if (state is LoadError) {
          widget = CommonErrorView(onTap: cubit.load);
        } else {
          widget = const SizedBox.shrink();
        }
        final navigation = buildNavigation(state);
        if (navigation != null) {
          if (useSafeArea) {
            widget = Column(children: [navigation, Expanded(child: widget)]);
          } else {
            widget = Stack(children: [widget, navigation]);
          }
        }
        final bgView = buildBgView(context, state);
        if (bgView != null) {
          widget = Stack(children: [bgView, widget]);
        }
        if (useSafeArea) {
          widget = SafeArea(child: widget);
        }
        return Scaffold(resizeToAvoidBottomInset: resizeToAvoidBottomInset, body: widget);
      },
      buildWhen: (pre, cur) => cur is Loading || cur is Loaded || cur is LoadError,
    );
  }

  double get topPadding => MediaQuery.of(context).padding.top;

  @mustCallSuper
  void listener(BuildContext context, BaseState state) {
    if (state is CommonNotify) {
      SmartDialog.showNotify(msg: state.msg, notifyType: state.type);
    }
  }

  Widget buildContent(BuildContext context, BaseState state);

  Widget? buildNavigation(BaseState state) => null;
}

class CommonEmptyView extends StatelessWidget {
  final String? hintText;
  final bool search;
  const CommonEmptyView({super.key, this.hintText, this.search = false});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(child: ThemeMark(Ornament.empty, size: const Size(204, 100), search: search)),
          const SizedBox(height: 14),
          Text(
            hintText ?? '暂无内容',
            textAlign: TextAlign.center,
            style: platformTextStyle(fontSize: 15, color: Theme.of(context).colorScheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}
