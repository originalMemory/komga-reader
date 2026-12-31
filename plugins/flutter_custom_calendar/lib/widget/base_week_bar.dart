import 'package:material_ui/material_ui.dart';

/// 顶部的固定的周显示
abstract class BaseWeekBar extends StatelessWidget {
  const BaseWeekBar({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(child: new Row(children: getWeekDayWidget()));
  }

  Widget getWeekBarItem(int index);

  List<Widget> getWeekDayWidget() => List.generate(7, (index) => Expanded(child: getWeekBarItem(index)));
}
