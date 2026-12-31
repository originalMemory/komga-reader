/// @author wuhb
/// @createdOn 2025/11/16
enum FlipDirection { rightward, leftward }

/// 翻页类型
enum FlipAnimType {
  cover, // 覆盖翻页
  slide, // 滑动翻页
  simulation; // 仿真翻页

  static const labels = {cover: '覆盖', slide: '滑动', simulation: '仿真'};
}

/// 单双页模式
enum PageMode {
  single, // 单页模式
  double, // 双页模式
}
