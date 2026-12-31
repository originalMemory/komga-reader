import 'package:flutter/widgets.dart';

/// @author wuhoubo
/// @createdOn 2021/09/15
mixin SafeStateMixin<T extends StatefulWidget> on State<T> {
  @override
  void setState(VoidCallback fn) {
    if (mounted) {
      super.setState(fn);
    }
  }
}
