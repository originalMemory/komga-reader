import 'dart:io';

// 由 Flutter 的资源转换器调用，产物只包含版本信息，不打包项目配置。
void main(List<String> args) {
  final input = File(args[0].substring('--input='.length));
  final output = File(args[1].substring('--output='.length));
  final version = RegExp(r'^version: *([^+\s]+)', multiLine: true).firstMatch(input.readAsStringSync())!.group(1)!;
  final git = Process.runSync('git', ['rev-parse', '--short', 'HEAD']);
  final commit = git.exitCode == 0 ? ' · ${git.stdout.toString().trim()}' : '';
  final now = DateTime.now().toString().substring(0, 16);
  output.writeAsStringSync('Komga 阅读  $version$commit\n构建于 $now');

  // 仅提交、切换分支时也要重新生成版本信息。
  final head = File('.git/HEAD');
  if (head.existsSync()) {
    final ref = head.readAsStringSync().trim();
    final branch = ref.startsWith('ref: ') ? ' .git/${ref.substring(5)}' : '';
    File('${output.path}.d').writeAsStringSync('${output.path}: tool/build_info.dart .git/HEAD$branch\n');
  }
}
