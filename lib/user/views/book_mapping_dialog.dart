import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:komga_reader/common/helper/book_path.dart';
import 'package:komga_reader/common/ui/reader_panel.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

class BookMappingDialog extends StatefulWidget {
  final Map<String, String> mappings;
  final String? prefix;

  const BookMappingDialog({super.key, required this.mappings, this.prefix});

  @override
  State<BookMappingDialog> createState() => _BookMappingDialogState();
}

class _BookMappingDialogState extends State<BookMappingDialog> {
  final _form = GlobalKey<FormState>();
  late final _source = TextEditingController(text: widget.prefix);
  late final _directory = TextEditingController(text: widget.mappings[widget.prefix]);

  @override
  void dispose() {
    _source.dispose();
    _directory.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    try {
      final uri = await FilePicker.pickDirectory(dialogTitle: '选择本地目录');
      if (uri != null && mounted) _directory.text = uri.toFilePath();
    } catch (e) {
      SmartDialog.showNotify(msg: '无法选择本地目录', notifyType: NotifyType.error);
    }
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    Navigator.pop(context, MapEntry(komgaPath(_source.text.trim())!, p.normalize(_directory.text.trim())));
  }

  @override
  Widget build(BuildContext context) {
    final example = Platform.isWindows ? r'D:\图书' : '/mnt/books';
    return BookDialog(
      width: 480,
      title: widget.prefix == null ? '添加路径映射' : '编辑路径映射',
      icon: Icons.folder_open_rounded,
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('取消')),
        FilledButton(onPressed: _save, child: const Text('保存')),
      ],
      child: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 16,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('例如将 /books 映射到 $example，/books/漫画/春.cbz 将从 ${p.join(example, '漫画', '春.cbz')} 读取。多条映射优先匹配最长的目录前缀。'),
            TextFormField(
              controller: _source,
              autofocus: true,
              decoration: const InputDecoration(labelText: '文件来源前缀', hintText: '/books'),
              validator: (value) {
                final prefix = komgaPath(value!.trim());
                if (prefix == null) return '请输入服务器上的绝对目录路径';
                if (widget.mappings.keys.any((key) => key != widget.prefix && sameKomgaPath(key, prefix))) {
                  return '该前缀已有映射，请编辑原映射';
                }
                return null;
              },
            ),
            TextFormField(
              controller: _directory,
              decoration: InputDecoration(
                labelText: '本地目录',
                hintText: example,
                suffixIcon: IconButton(
                  tooltip: '选择本地目录',
                  onPressed: _pick,
                  icon: const Icon(Icons.folder_open_rounded),
                ),
              ),
              validator: (value) => p.isAbsolute(value!.trim()) ? null : '请选择或输入本地绝对路径',
              onFieldSubmitted: (_) => _save(),
            ),
          ],
        ),
      ),
    );
  }
}
