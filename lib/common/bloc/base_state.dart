import 'package:dio/dio.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';

/// @author wuhoubo
/// @createdOn 2021/09/09

/// 基础状态
/// 所有 Cubit 状态必须继承此类
class BaseState extends Equatable {
  T? asOrNull<T>() => this is T ? this as T : null;

  @override
  List<Object?> get props => [];
}

/// 加载中状态
mixin Loading on BaseState {}

/// 加载完成状态
mixin Loaded on BaseState {}

/// 加载错误状态
mixin LoadError on BaseState {
  CustomError get error;
}

class CustomError extends Equatable {
  final String message;

  const CustomError._({required this.message});

  @override
  List<Object?> get props => [message];

  factory CustomError.dio(DioException error) {
    var msg = '${error.response?.statusCode} ${error.message}';
    final data = error.response?.data;
    if (data is Map && data.containsKey('detail')) {
      msg = data['detail'].toString();
    } else {
      msg = error.message ?? '';
    }
    return CustomError._(message: msg);
  }

  factory CustomError.any(Object error) {
    if (error is DioException) {
      return CustomError.dio(error);
    }
    return CustomError._(message: error.toString());
  }
}

class CommonLoaded extends BaseState with Loaded {
  CommonLoaded();
}

class CommonLoading extends BaseState with Loading {
  CommonLoading();
}

class CommonNotify extends BaseState {
  final String msg;
  final NotifyType type;

  CommonNotify({required this.msg, required this.type });

  @override
  List<Object?> get props => [type, msg];

  factory CommonNotify.error(Object error) {
    return CommonNotify(type: NotifyType.failure, msg: CustomError.any(error).message);
  }
}

class CommonEmpty extends BaseState with Loaded {
  final String? hintText;
  CommonEmpty({this.hintText});

  @override
  List<Object?> get props => [hintText];
}

class CommonLoadError extends BaseState with LoadError {
  @override
  final CustomError error;

  CommonLoadError({required this.error});
  
  factory CommonLoadError.any(Object err) {
    return CommonLoadError(error: CustomError.any(err));
  }

  @override
  List<Object?> get props => [error];
}

abstract class CommonCubit extends Cubit<BaseState> {
  CommonCubit() : super(BaseState());

  Future load();
}
