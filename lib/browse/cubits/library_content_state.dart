part of 'library_content_cubit.dart';

/// @author wuhb
/// @createdOn 2025/11/27
class LibraryContentLoaded extends BaseState with Loaded {
  final LibrarySubVo vo;

  final bool loading;

  LibraryContentLoaded({required this.vo, this.loading = false});

  @override
  List<Object?> get props => [vo, loading];
}

