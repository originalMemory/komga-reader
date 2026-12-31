import 'package:komga_reader/common/ui/landscape.dart';
import 'package:komga_reader/common/platform_value.dart';
import 'package:flutter/services.dart';

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

class BookPagination extends StatelessWidget {
  final int page;
  final int total;
  final ValueChanged<int> onChanged;

  final int? pageSize;
  final ValueChanged<int>? onSizeChanged;

  const BookPagination({
    super.key,
    required this.page,
    required this.total,
    required this.onChanged,
    this.pageSize,
    this.onSizeChanged,
  });

  @override
  Widget build(BuildContext context) {
    final count = math.min(5, total);
    final start = (page - 2).clamp(0, total - count);
    final colors = Theme.of(context).colorScheme;

    Widget arrow(IconData icon, String label, int target) =>
        IconButton(icon: Icon(icon), tooltip: label, onPressed: target == page ? null : () => onChanged(target));

    Widget controls({bool numbers = true, bool ends = true}) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (ends) arrow(Icons.first_page_rounded, '首页', 0),
        arrow(Icons.chevron_left_rounded, '上一页', math.max(0, page - 1)),
        if (numbers)
          for (var i = start; i < start + count; i++)
            Semantics(
              selected: i == page,
              child: TextButton(
                style: TextButton.styleFrom(
                  minimumSize: const Size.square(40),
                  padding: isDesktop ? EdgeInsets.zero : null,
                  shape: isDesktop ? RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)) : null,
                  foregroundColor: colors.onSurface,
                  disabledForegroundColor: colors.onPrimary,
                  disabledBackgroundColor: colors.primary,
                  backgroundBuilder: i == page
                      ? (_, _, child) => Ink(decoration: BoxDecoration(gradient: jadeGradient(colors)), child: child)
                      : null,
                ),
                onPressed: i == page ? null : () => onChanged(i),
                child: Text('${i + 1}'),
              ),
            ),
        arrow(Icons.chevron_right_rounded, '下一页', math.min(total - 1, page + 1)),
        if (ends) arrow(Icons.last_page_rounded, '末页', total - 1),
      ],
    );

    if (isDesktop) {
      return LayoutBuilder(
        builder: (context, bounds) {
          final wide = bounds.maxWidth >= 720;
          final label = platformTextStyle(fontSize: 13, color: colors.onSurfaceVariant);
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: GlassSurface(
              tone: GlassTone.bar,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: SizedBox(
                height: 60,
                child: NavigationToolbar(
                  middleSpacing: 8,
                  leading: pageSize == null || bounds.maxWidth < 490
                      ? null
                      : Center(
                          widthFactor: 1,
                          child: GlassMenuButton<int>(
                            context,
                            tooltip: '每页数量',
                            constraints: const BoxConstraints.tightFor(width: 168),
                            borderRadius: BorderRadius.circular(12),
                            items: [
                              for (final size in const [20, 40, 80])
                                CheckedPopupMenuItem(
                                  value: size,
                                  checked: size == pageSize,
                                  child: Text('每页 $size 项', style: label),
                                ),
                            ],
                            onSelected: (size) {
                              if (size != pageSize) onSizeChanged?.call(size);
                            },
                            child: SizedBox(
                              height: kMinInteractiveDimension,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text('每页 $pageSize 项', style: label),
                                  Icon(Icons.expand_more_rounded, size: 18, color: colors.onSurfaceVariant),
                                ],
                              ),
                            ),
                          ),
                        ),
                  middle: controls(numbers: wide, ends: bounds.maxWidth >= 390),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 8,
                    children: [
                      if (wide) Text('跳至', style: label),
                      SizedBox(
                        width: 52,
                        child: _PageInput(key: ValueKey((page, total)), page: page, total: total, onChanged: onChanged),
                      ),
                      Text('/ $total 页', style: label),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: FittedBox(fit: BoxFit.scaleDown, child: controls()),
    );
  }
}

class _PageInput extends StatefulWidget {
  final int page;
  final int total;
  final ValueChanged<int> onChanged;

  const _PageInput({super.key, required this.page, required this.total, required this.onChanged});

  @override
  State<_PageInput> createState() => _PageInputState();
}

class _PageInputState extends State<_PageInput> {
  late final _controller = TextEditingController(text: '${widget.page + 1}');

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: BorderSide(color: colors.primary.withValues(alpha: .22)),
    );
    return Focus(
      skipTraversal: true,
      onFocusChange: (focused) {
        if (!focused) _controller.text = '${widget.page + 1}';
      },
      child: TextField(
        controller: _controller,
        style: platformTextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: colors.primary),
        textAlign: TextAlign.center,
        selectAllOnFocus: true,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        decoration: InputDecoration(
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(vertical: 8),
          fillColor: colors.primary.withValues(alpha: .06),
          enabledBorder: border,
          focusedBorder: border.copyWith(borderSide: BorderSide(color: colors.primary, width: 1.5)),
        ),
        onSubmitted: (value) {
          final target = int.tryParse(value);
          if (target != null && target >= 1 && target <= widget.total && target != widget.page + 1) {
            widget.onChanged(target - 1);
          }
        },
      ),
    );
  }
}
