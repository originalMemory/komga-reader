import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:material_ui/material_ui.dart';
import 'package:komga_reader/common/global_constant.dart';
import 'package:komga_reader/common/platform_value.dart';
import 'package:komga_reader/common/ui/ui_motion.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:komga_reader/read/models/html_content.dart';
import 'package:komga_reader/read/utils/epub_html_extractor.dart';

/// 缩略图和预排的邻页只显示入口，用户点击后才解压媒体并创建播放器。
class EpubMedia extends StatelessWidget {
  final EpubClip clip;
  final EpubHtmlExtractor book;

  const EpubMedia(this.clip, this.book, {super.key});

  @override
  Widget build(BuildContext context) {
    if (clip.path.isEmpty) return const Center(child: Text('未找到书内媒体'));
    if (!clip.video) return _Playback(clip, book);
    final poster = clip.poster;
    return Center(
      child: AspectRatio(
        aspectRatio: 16 / 9,
        child: Material(
          color: Colors.black87,
          borderRadius: BorderRadius.circular(14),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () {
              _PlaybackState._audio?.pause();
              showDialog<void>(
                context: context,
                animationStyle: UiMotion.dialog(context),
                builder: (_) => _Playback(clip, book),
              );
            },
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (poster != null)
                  Image.memory(book.readResource(poster), fit: BoxFit.contain, errorBuilder: (_, _, _) => const SizedBox()),
                Center(
                  child: Icon(
                    Icons.play_circle_fill_rounded,
                    size: 54,
                    color: Colors.white,
                    shadows: const [Shadow(blurRadius: 10)],
                    semanticLabel: '播放视频 ${clip.title}',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Playback extends StatefulWidget {
  final EpubClip clip;
  final EpubHtmlExtractor book;

  const _Playback(this.clip, this.book);

  @override
  State<_Playback> createState() => _PlaybackState();
}

class _PlaybackState extends State<_Playback> {
  static Player? _audio;
  double? _drag;

  static void _activate(Player player) {
    if (_audio == player) return;
    _audio?.pause();
    _audio = player;
  }

  Player? _player;
  Future<void> Function()? _releasePlayer;
  VideoController? _video;
  AppLifecycleListener? _lifecycle;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    if (widget.clip.video) _start();
  }

  Future<void> _start() async {
    if (_failed) _release();
    _failed = false;
    try {
      MediaKit.ensureInitialized();
      final player = Player(configuration: const PlayerConfiguration(protocolWhitelist: ['file']));
      _player = player;
      _releasePlayer = widget.book.registerPlayer(player.dispose);
      if (widget.clip.video) {
        _video = VideoController(player);
      } else {
        _activate(player);
        _lifecycle = AppLifecycleListener(onPause: player.pause);
        setState(() {});
      }
      player.stream.error.listen((_) {
        if (_player == player) setState(() => _failed = true);
      });
      await player.open(Media(widget.book.mediaFile(widget.clip.path).path));
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  void _release() {
    if (_audio == _player) _audio = null;
    _lifecycle?.dispose();
    _releasePlayer?.call();
    _releasePlayer = null;
    _player = null;
  }

  @override
  void dispose() {
    _release();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.clip.video) return _videoView();
    final colors = Theme.of(context).colorScheme;
    final player = _player;
    return Material(
      color: colors.primaryContainer.withValues(alpha: .75),
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        height: 56,
        child: player == null || _failed
            ? TextButton.icon(
                onPressed: _start,
                icon: Icon(_failed ? Icons.refresh : Icons.play_circle_fill_rounded),
                label: Text(
                  _failed
                      ? '音频播放失败，重试'
                      : widget.clip.title.isEmpty
                      ? '播放音频'
                      : widget.clip.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              )
            : _audioBar(player),
      ),
    );
  }

  Widget _videoView() {
    final player = _player;
    return Material(
      color: Colors.black,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (_failed)
            const Center(
              child: Text('视频播放失败', style: TextStyle(color: Colors.white)),
            )
          else if (_video != null)
            MaterialDesktopVideoControlsTheme(
              normal: MaterialDesktopVideoControlsThemeData(
                keyboardShortcuts: {
                  const SingleActivator(LogicalKeyboardKey.escape): () => Navigator.pop(context),
                  const SingleActivator(LogicalKeyboardKey.space): player!.playOrPause,
                  for (final (key, seconds) in [(LogicalKeyboardKey.arrowLeft, -5), (LogicalKeyboardKey.arrowRight, 5)])
                    SingleActivator(key): () => player.seek(player.state.position + Duration(seconds: seconds)),
                },
              ),
              fullscreen: kDefaultMaterialDesktopVideoControlsThemeDataFullscreen,
              // 播放器暂停或销毁时会释放系统常亮，阅读器已接管时不要重复申请。
              child: Video(controller: _video!, wakelock: isDesktop || !GlobalConstant.instance.keepScreenOn),
            ),
          SafeArea(
            child: Align(
              alignment: Alignment.topRight,
              child: IconButton.filledTonal(
                tooltip: '关闭',
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _time(int seconds) => '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';

  Widget _audioBar(Player player) {
    return Row(
      children: [
        StreamBuilder(
          stream: player.stream.playing,
          builder: (_, _) => IconButton(
            tooltip: player.state.playing ? '暂停' : '播放',
            icon: Icon(player.state.playing ? Icons.pause_rounded : Icons.play_arrow_rounded),
            onPressed: () {
              if (!player.state.playing) _activate(player);
              player.playOrPause();
            },
          ),
        ),
        Expanded(
          child: StreamBuilder(
            stream: player.stream.position,
            builder: (_, _) {
              final length = player.state.duration.inMilliseconds;
              final position = _drag ?? player.state.position.inMilliseconds.clamp(0, length).toDouble();
              return Row(
                children: [
                  Expanded(
                    child: Slider(
                      value: position,
                      max: length.toDouble(),
                      onChanged: (v) => setState(() => _drag = v),
                      onChangeEnd: (v) {
                        player.seek(Duration(milliseconds: v.round()));
                        setState(() => _drag = null);
                      },
                    ),
                  ),
                  Text('${_time(position ~/ 1000)} / ${_time(length ~/ 1000)}', style: const TextStyle(fontSize: 12)),
                  const SizedBox(width: 14),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}
