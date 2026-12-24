import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:youtube_downloader/core/providers.dart';
import 'package:youtube_downloader/core/theme/app_theme.dart';
import 'package:youtube_downloader/core/utils/error_messages.dart';
import 'package:youtube_downloader/core/utils/url_utils.dart';
import 'package:youtube_downloader/core/widgets/brand_header.dart';
import 'package:youtube_downloader/features/accounts/accounts_sheet.dart';
import 'package:youtube_downloader/features/download/widgets/media_panel.dart';
import 'package:youtube_downloader/features/download/widgets/recent_downloads.dart';

class _PlatformInfo {
  const _PlatformInfo(this.name, this.icon, this.color, this.example);

  final String name;
  final IconData icon;
  final Color color;
  final String example;
}

const _platforms = [
  _PlatformInfo('YouTube', Icons.play_circle_fill, Color(0xFFFF4D5E), 'https://www.youtube.com/watch?v=…'),
  _PlatformInfo('Instagram', Icons.camera_alt_outlined, Color(0xFFFF6FB5), 'https://www.instagram.com/reel/…'),
  _PlatformInfo('Facebook', Icons.facebook, Color(0xFF6C8CFF), 'https://www.facebook.com/watch/?v=…'),
  _PlatformInfo('TikTok', Icons.music_note, Colors.white, 'https://www.tiktok.com/@name/video/…'),
  _PlatformInfo('Vimeo', Icons.videocam, AppColors.cyan, 'https://vimeo.com/…'),
  _PlatformInfo('X', Icons.alternate_email, Colors.white, 'https://x.com/name/status/…'),
];

const _defaultHint = 'Paste a video link';

/// Home of the app: paste a link, pick a quality, download.
class DownloadPage extends ConsumerStatefulWidget {
  const DownloadPage({super.key});

  @override
  ConsumerState<DownloadPage> createState() => _DownloadPageState();
}

class _DownloadPageState extends ConsumerState<DownloadPage> {
  final _controller = TextEditingController();
  final _focus = FocusNode();
  String? _url;
  String? _error;
  String _hint = _defaultHint;

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _submit() {
    final raw = _controller.text.trim();
    if (raw.isEmpty) {
      setState(() {
        _url = null;
        _error = 'Paste a video link first';
      });
      return;
    }
    final url = normalizeUrl(raw);
    setState(() {
      _url = url;
      _error = url == null ? 'This is not a valid link' : null;
    });
    if (url != null) _focus.unfocus();
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text;
    if (text == null || !mounted) return;
    _controller.text = text.trim();
    _submit();
  }

  void _clear() {
    _controller.clear();
    setState(() {
      _url = null;
      _error = null;
    });
  }

  void _showExample(_PlatformInfo platform) {
    setState(() {
      _hint = platform.example;
      _error = null;
    });
    _focus.requestFocus();
  }

  Future<void> _updateEngine() async {
    final messenger = ScaffoldMessenger.of(context);
    messenger.showSnackBar(
      const SnackBar(content: Text('Updating the download engine…')),
    );
    try {
      final status = await ref.read(ytDlpServiceProvider).updateEngine();
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            status == 'ALREADY_UP_TO_DATE'
                ? 'The engine is already up to date.'
                : 'Engine updated.',
          ),
        ),
      );
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(describeError(error))));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            BrandHeader(
              actions: [
                IconButton(
                  tooltip: 'Accounts (log in)',
                  icon: const Icon(Icons.manage_accounts_outlined),
                  onPressed: () => showAccountsSheet(context),
                ),
                IconButton(
                  tooltip: 'Update download engine',
                  icon: const Icon(Icons.system_update_alt),
                  onPressed: _updateEngine,
                ),
              ],
            ),
            const SizedBox(height: 8),
            _HeroCard(
              controller: _controller,
              focusNode: _focus,
              hint: _hint,
              error: _error,
              onChanged: () => setState(() => _error = null),
              onPaste: _paste,
              onClear: _clear,
              onSubmit: _submit,
            ),
            if (_url != null) ...[
              const SizedBox(height: 20),
              MediaPanel(url: _url!),
            ],
            const SizedBox(height: 28),
            const _SectionTitle(
              'Supported platforms',
              trailing: 'Tap for an example',
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 84,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _platforms.length,
                separatorBuilder: (_, __) => const SizedBox(width: 10),
                itemBuilder: (_, i) => _PlatformTile(
                  platform: _platforms[i],
                  onTap: () => _showExample(_platforms[i]),
                ),
              ),
            ),
            const SizedBox(height: 28),
            const RecentDownloads(),
            const SizedBox(height: 20),
            const _Disclaimer(),
          ],
        ),
      ),
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({
    required this.controller,
    required this.focusNode,
    required this.hint,
    required this.error,
    required this.onChanged,
    required this.onPaste,
    required this.onClear,
    required this.onSubmit,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final String hint;
  final String? error;
  final VoidCallback onChanged;
  final VoidCallback onPaste;
  final VoidCallback onClear;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    const headline = TextStyle(
      color: Colors.white,
      fontSize: 38,
      height: 1.08,
      fontWeight: FontWeight.w800,
      letterSpacing: -1,
    );
    final hasText = controller.text.isNotEmpty;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF14263D), Color(0xFF0C1626)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: const Color(0xFF1F3552)),
        boxShadow: [
          BoxShadow(
            color: AppColors.cyan.withValues(alpha: 0.08),
            blurRadius: 40,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(
                  color: AppColors.cyan.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.cyan.withValues(alpha: 0.3)),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.smart_display_outlined, size: 16, color: AppColors.cyan),
                    SizedBox(width: 8),
                    Text(
                      'VIDEO DOWNLOADER',
                      style: TextStyle(
                        color: AppColors.cyan,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: AppColors.cyan.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(Icons.download_rounded, color: AppColors.cyan),
              ),
            ],
          ),
          const SizedBox(height: 22),
          const FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text('Find it. Save it.', style: headline),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: ShaderMask(
              blendMode: BlendMode.srcIn,
              shaderCallback: (bounds) => AppColors.gradient.createShader(bounds),
              child: const Text('Watch it later.', style: headline),
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Paste a video link to save it to your phone.',
            style: TextStyle(color: AppColors.muted, fontSize: 15),
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.only(left: 16, right: 6),
            decoration: BoxDecoration(
              color: AppColors.inset,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: error != null ? AppColors.danger : AppColors.border,
              ),
            ),
            child: Row(
              children: [
                const Icon(Icons.link, color: AppColors.muted),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: controller,
                    focusNode: focusNode,
                    keyboardType: TextInputType.url,
                    textInputAction: TextInputAction.go,
                    style: const TextStyle(fontSize: 16),
                    onChanged: (_) => onChanged(),
                    onSubmitted: (_) => onSubmit(),
                    decoration: InputDecoration(
                      hintText: hint,
                      hintStyle: const TextStyle(color: AppColors.muted),
                      filled: false,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(vertical: 18),
                    ),
                  ),
                ),
                hasText
                    ? IconButton(
                        tooltip: 'Clear',
                        icon: const Icon(Icons.clear, color: AppColors.muted),
                        onPressed: onClear,
                      )
                    : TextButton.icon(
                        onPressed: onPaste,
                        icon: const Icon(Icons.content_paste_rounded, size: 18),
                        label: const Text(
                          'Paste',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
              ],
            ),
          ),
          if (error != null)
            Padding(
              padding: const EdgeInsets.only(top: 8, left: 4),
              child: Text(
                error!,
                style: const TextStyle(color: AppColors.danger, fontSize: 13),
              ),
            ),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: onSubmit,
            icon: const Icon(Icons.download_rounded),
            label: const Text('Download'),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.cyan,
              foregroundColor: AppColors.onCyan,
              minimumSize: const Size.fromHeight(56),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
              textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title, {this.trailing});

  final String title;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
        ),
        const Spacer(),
        if (trailing != null)
          Text(trailing!, style: const TextStyle(color: AppColors.muted, fontSize: 13)),
      ],
    );
  }
}

class _PlatformTile extends StatelessWidget {
  const _PlatformTile({required this.platform, required this.onTap});

  final _PlatformInfo platform;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.card,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: AppColors.border),
      ),
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          width: 92,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(platform.icon, color: platform.color, size: 26),
              const SizedBox(height: 8),
              Text(
                platform.name,
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Disclaimer extends StatelessWidget {
  const _Disclaimer();

  @override
  Widget build(BuildContext context) {
    return const Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.only(top: 2),
          child: Icon(Icons.info_outline, size: 18, color: AppColors.muted),
        ),
        SizedBox(width: 10),
        Expanded(
          child: Text(
            'Only download videos you own or have permission to save.',
            style: TextStyle(color: AppColors.muted, fontSize: 14),
          ),
        ),
      ],
    );
  }
}
