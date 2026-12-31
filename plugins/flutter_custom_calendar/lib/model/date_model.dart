import 'package:flutter_custom_calendar/utils/date_util.dart';
import 'package:flutter_custom_calendar/utils/lunar_util.dart';

/// 日期的实体类
class DateModel {
  int year;
  int month;
  int day;

  // TODO: 优化结构
  /// 农历日期
  List<int> _lunar = [];

  /// 农历字符串
  String get lunarDayString {
    if (_solarTerm.isNotEmpty) {
      return _solarTerm;
    } else if (_gregorianFestival.isNotEmpty) {
      return _gregorianFestival;
    } else if (_traditionFestival.isNotEmpty) {
      return _traditionFestival;
    } else {
      return LunarUtil.numToChinese(_lunar[1], _lunar[2], _lunar[3]);
    }
  }

  String get lunarMonthString {
    return LunarUtil.numToChineseMonth(_lunar[1], _lunar[3]);
  }

  bool get lunarIsNum {
    return lunarDayString == LunarUtil.numToChinese(_lunar[1], _lunar[2], _lunar[3]);
  }

  /// 24节气
  String get _solarTerm => LunarUtil.getSolarTerm(year, month, day);

  /// 公历节日
  String get _gregorianFestival {
    String result = LunarUtil.gregorianFestival(month, day);
    if (result.isNotEmpty) {
      return result;
    }
    return LunarUtil.getSpecialFestival(year, month, day);
  }

  /// 传统农历节日
  String get _traditionFestival => LunarUtil.getTraditionFestival(_lunar[0], _lunar[1], _lunar[2]);

  /// 是否是当前月份
  bool isCurrentMonth = false;

  ///自定义的额外数据
  Object? extraData;

  /// 是否在范围内,比如可以实现在某个范围外，设置置灰的功能
  bool isInRange = false;

  /// 是否被选中，用来实现一些标记或者选择功能
  bool isSelected = false;
  bool isCanClick = true; //todo:是否可点击：设置范围外的日历不可点击，或者可以通过自定义拦截点击事件来设置true或者false
  /// 是否是周末
  bool get isWeekend => DateUtil.isWeekend(getDateTime());

  /// 是否是闰年
  bool get isLeapYear => DateUtil.isLeapYear(year);

  /// 是否是今天
  bool get isCurrentDay => DateUtil.isCurrentDay(year, month, day);

  @override
  String toString() {
    return 'DateModel{year: $year, month: $month, day: $day}';
  }

  /// 转化成DateTime格式
  DateTime getDateTime() {
    return new DateTime(year, month, day);
  }

  DateModel(this.year, this.month, this.day) {
    _lunar = LunarUtil.solarToLunar(year, month, day);
  }

  /// 根据DateTime创建对应的model
  static DateModel fromDateTime(DateTime dateTime) => DateModel(dateTime.year, dateTime.month, dateTime.day);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DateModel &&
          runtimeType == other.runtimeType &&
          year == other.year &&
          month == other.month &&
          day == other.day;

  @override
  int get hashCode => year.hashCode ^ month.hashCode ^ day.hashCode;

  /// 是否是同一天
  bool isSameWith(DateModel dateModel) =>
    year == dateModel.year && month == dateModel.month && day == dateModel.day;

  /// 是否在某天之后
  bool isAfter(DateModel dateModel) => getDateTime().isAfter(dateModel.getDateTime());

  /// 是否在某天之前
  bool isBefore(DateModel dateModel) => getDateTime().isBefore(dateModel.getDateTime());

  bool isEqualWithDateTime(DateTime dateTime) {
    return year == dateTime.year && month == dateTime.month && day == dateTime.day;
  }
}
