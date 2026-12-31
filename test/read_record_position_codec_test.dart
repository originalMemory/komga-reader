import 'package:flutter_test/flutter_test.dart';
import 'package:komga_reader/read/models/epub_reader_index.dart';

void main() {
  test('encode n>0', () {
    expect(EpubReaderIndex.encodeStored(12, 3, 10), '12-3/10');
  });

  test('encode n==0 only chapter', () {
    expect(EpubReaderIndex.encodeStored(5, 0, 0), '5');
  });

  test('parse legacy digits', () {
    final p = EpubReaderIndex.fromStored('12');
    expect(p.chapter, 12);
    expect(p.page, EpubReaderIndex.noStoredPagination);
    expect(p.totalPage, EpubReaderIndex.noStoredPagination);
  });

  test('parse chapter-page/totalPage', () {
    final p = EpubReaderIndex.fromStored('12-3/10');
    expect(p.chapter, 12);
    expect(p.page, 3);
    expect(p.totalPage, 10);
  });
}
