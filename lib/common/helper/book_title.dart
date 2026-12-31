import 'package:komga_reader/common/db/drift_db.dart' show BookInfo;
import 'package:komga_reader/common/model/book.dart';

extension BookDisplayTitle on Book {
  String get displayTitle => metadata.title;
}

extension BookInfoDisplayTitle on BookInfo {
  String get displayTitle => name;
}
