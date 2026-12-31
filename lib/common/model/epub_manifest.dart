import 'package:json_annotation/json_annotation.dart';
import 'package:equatable/equatable.dart';

part 'epub_manifest.g.dart';

@JsonSerializable()
class EpubManifest extends Equatable {
  final String context;
  final EpubMetadata metadata;
  final List<EpubLink> links;
  final List<EpubLink> images;
  final List<EpubLink> readingOrder;
  final List<EpubLink> resources;
  final List<EpubTocItem> toc;
  final List<EpubLink> landmarks;
  final List<EpubLink> pageList;

  EpubManifest({
    required this.context,
    required this.metadata,
    required this.links,
    required this.images,
    required this.readingOrder,
    required this.resources,
    required this.toc,
    required this.landmarks,
    required this.pageList,
  });

  factory EpubManifest.fromJson(Map<String, dynamic> json) => _$EpubManifestFromJson(json);
  Map<String, dynamic> toJson() => _$EpubManifestToJson(this);

  @override
  List<Object?> get props => [
        context,
        metadata,
        links,
        images,
        readingOrder,
        resources,
        toc,
        landmarks,
        pageList,
      ];

  static String anchorOf(String href) => Uri.decodeComponent(Uri.parse(href).fragment);

  late final bookmarkChapters = {for (final (i, link) in readingOrder.indexed) link.getHrefWithoutResource(): i};

  int chapterIndexForHref(String href) {
    final exact = readingOrder.indexWhere((link) => link.href == href);
    if (exact != -1 || !href.contains('#')) return exact;
    final file = href.split('#').first;
    return readingOrder.indexWhere((link) => link.href == file);
  }

  late final _tocByHref = _indexToc();

  Map<String, EpubTocItem> _indexToc() {
    final index = <String, EpubTocItem>{};
    void visit(EpubTocItem item) {
      final href = item.href;
      if (href.isNotEmpty) {
        index[href] = item;
        // 一个文件对应多个锚点时，完整链接优先，否则用第一个小节代表该章。
        if (href.contains('#')) index.putIfAbsent(href.split('#').first, () => item);
      }
      item.children?.forEach(visit);
    }

    toc.forEach(visit);
    return index;
  }

  EpubTocItem? tocItemAt(int? chapter) {
    if (chapter == null || chapter < 0 || chapter >= readingOrder.length) return null;
    return _tocByHref[readingOrder[chapter].href];
  }

  int? chapterForBookmark(int position, String? name, String? href) {
    if (href != null) return bookmarkChapters[href];
    final valid = position >= 0 && position < readingOrder.length;
    if (name == null || name.isEmpty) return valid ? position : null;
    if (valid && chapterTitle(position) == name) return position;
    final matches = [
      for (var i = 0; i < readingOrder.length; i++)
        if (chapterTitle(i) == name) i,
    ];
    if (matches.length == 1) return matches.single;
    return valid && chapterTitle(position).isEmpty ? position : null;
  }

  String chapterTitle(int chapter) => tocItemAt(chapter)?.title ?? '';
}

@JsonSerializable()
class EpubMetadata extends Equatable {
  final String title;
  final String conformsTo;
  final DateTime modified;
  final String? published;
  final String? language;
  final List<String>? contributor;
  final String? description;
  final int? numberOfPages;
  final EpubBelongsTo? belongsTo;
  final EpubRendition? rendition;

  const EpubMetadata({
    required this.title,
    required this.conformsTo,
    required this.modified,
    this.published,
    this.language,
    this.contributor,
    this.description,
    this.numberOfPages,
    this.belongsTo,
    this.rendition,
  });

  factory EpubMetadata.fromJson(Map<String, dynamic> json) => _$EpubMetadataFromJson(json);
  Map<String, dynamic> toJson() => _$EpubMetadataToJson(this);

  @override
  List<Object?> get props => [
        title,
        conformsTo,
        modified,
        published,
        language,
        contributor,
        description,
        numberOfPages,
        belongsTo,
        rendition,
      ];
}

@JsonSerializable()
class EpubBelongsTo extends Equatable {
  final List<EpubSeries>? series;

  const EpubBelongsTo({
    this.series,
  });

  factory EpubBelongsTo.fromJson(Map<String, dynamic> json) => _$EpubBelongsToFromJson(json);
  Map<String, dynamic> toJson() => _$EpubBelongsToToJson(this);

  @override
  List<Object?> get props => [series];
}

@JsonSerializable()
class EpubSeries extends Equatable {
  final String name;
  final double position;

  const EpubSeries({
    required this.name,
    required this.position,
  });

  factory EpubSeries.fromJson(Map<String, dynamic> json) => _$EpubSeriesFromJson(json);
  Map<String, dynamic> toJson() => _$EpubSeriesToJson(this);

  @override
  List<Object?> get props => [name, position];
}

@JsonSerializable()
class EpubRendition extends Equatable {
  final String layout;

  const EpubRendition({
    required this.layout,
  });

  factory EpubRendition.fromJson(Map<String, dynamic> json) => _$EpubRenditionFromJson(json);
  Map<String, dynamic> toJson() => _$EpubRenditionToJson(this);

  @override
  List<Object?> get props => [layout];
}

@JsonSerializable()
class EpubLink extends Equatable {
  final String? rel;
  final String href;
  final String? type;
  final String? title;

  const EpubLink({
    this.rel,
    required this.href,
    this.type,
    this.title,
  });

  factory EpubLink.fromJson(Map<String, dynamic> json) => _$EpubLinkFromJson(json);
  Map<String, dynamic> toJson() => _$EpubLinkToJson(this);

  @override
  List<Object?> get props => [rel, href, type, title];

  String getHrefWithoutResource() => href.split('/resource/').last;

  // Manifest 使用 URL，positions 和压缩包中使用原始文件名。
  String get resourcePath => Uri.parse(getHrefWithoutResource()).pathSegments.join('/');
}

@JsonSerializable()
class EpubTocItem extends Equatable {
  final String title;
  final String href;
  final List<EpubTocItem>? children;

  const EpubTocItem({
    required this.title,
    required this.href,
    this.children,
  });

  factory EpubTocItem.fromJson(Map<String, dynamic> json) => _$EpubTocItemFromJson(json);
  Map<String, dynamic> toJson() => _$EpubTocItemToJson(this);

  @override
  List<Object?> get props => [title, href, children];
}

