import 'package:material_ui/material_ui.dart';
import 'package:vector_graphics/vector_graphics.dart';

enum BookTheme implements ThemeExtension<BookTheme> {
  jade('山水', '青缎云水', 0xffeff7f3, 0xff0d1b2a),
  orrery('星仪', '星盘鎏金', 0xfffaf6ef, 0xff19152b),
  petal('花笺', '花枝织锦', 0xfffff7f0, 0xff251622),
  tide('潮汐', '浮光水母', 0xfff1f6f9, 0xff101f34),
  folio('铅印', '胡桃金箔', 0xfff7edd7, 0xff241e1b),
  seasons('四时', '青黛书衣', 0xfffaf1de, 0xff16262b),
  lantern('幽灯', '玄竹流金', 0xfff5f4e9, 0xff102622),
  plain('留白', '素面', 0xfff7f7f5, 0xff181818);

  const BookTheme(this.label, this.frameLabel, this._day, this._night);
  final String label;
  final String frameLabel;
  final int _day;
  final int _night;

  static BookTheme of(BuildContext context) => Theme.of(context).extension<BookTheme>() ?? jade;

  Color paper(bool dark) => Color(dark ? _night : _day);
  Color shade(bool dark) => dark ? Color.lerp(paper(true), Colors.black, .55)! : paper(true);

  Color ink(bool dark) => switch (this) {
    BookTheme.plain => Color(dark ? 0xffa3dfd1 : 0xff12615c),
    BookTheme.lantern => Color(dark ? 0xffffc678 : 0xff79501e),
    BookTheme.seasons => Color(dark ? 0xffeec890 : 0xff996021),
    BookTheme.folio => Color(dark ? 0xffedb987 : 0xff844c32),
    BookTheme.tide => Color(dark ? 0xff8cdcff : 0xff22628a),
    BookTheme.jade => Color(dark ? 0xff90d9cd : 0xff256c67),
    BookTheme.orrery => Color(dark ? 0xffb5a4ea : 0xff51407d),
    BookTheme.petal => Color(dark ? 0xffeda3c1 : 0xff9d415e),
  };

  String themeCover(bool dark) => 'assets/bg/$name-cover-${dark ? 'night' : 'day'}.webp';

  String background(bool dark, {bool phone = false}) =>
      'assets/bg/$name-${phone ? 'phone' : 'wide'}-${dark ? 'night' : 'day'}.webp';

  String mangaBackground(bool dark) =>
      'assets/bg/$name-manga-${dark ? 'night' : 'day'}.webp';

  Widget ornament(String kind, bool dark, {required double width, required double height}) {
    if (this == BookTheme.plain) {
      return SizedBox(
        width: width,
        height: height,
        child: kind == 'volume'
            ? Icon(Icons.menu_book_outlined, size: height * .65, color: ink(dark))
            : Center(child: Container(width: width * .45, height: 1, color: ink(dark).withAlpha(100))),
      );
    }
    return VectorGraphic(
      loader: AssetBytesLoader('assets/ornaments/$name-$kind-${dark ? 'night' : 'day'}.vec'),
      width: width,
      height: height,
      excludeFromSemantics: true,
    );
  }

  @override
  Object get type => BookTheme;
  @override
  BookTheme copyWith() => this;
  @override
  BookTheme lerp(BookTheme? other, double t) => t < .5 ? this : other ?? this;
}
