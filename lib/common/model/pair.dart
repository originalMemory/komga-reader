import 'package:equatable/equatable.dart';

/// @author wuhoubo
/// @createdOn 2021/05/08
class Pair<E, F> extends Equatable {
  final E first;
  final F second;

  const Pair(this.first, this.second);

  @override
  List<Object?> get props => [first, second];
}
