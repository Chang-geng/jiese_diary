import 'dart:convert';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import '../../providers/settings_providers.dart';
import '../../services/settings_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_dimens.dart';
import '../../theme/app_text_styles.dart';
import 'image_viewer_screen.dart';
import 'offline_calm_card.dart';

class _ImageResult {
  final String url;
  final int totalMatched;

  const _ImageResult({
    required this.url,
    required this.totalMatched,
  });
}

/// 静心图库页：随机图片 + 分类筛选 + 双层容灾 + 离线兜底。
class CalmScreen extends ConsumerStatefulWidget {
  const CalmScreen({super.key});

  @override
  ConsumerState<CalmScreen> createState() => _CalmScreenState();
}

class _CalmScreenState extends ConsumerState<CalmScreen> {
  String _apiUrl = SettingsService.defaultRandomImageApiUrl;
  String _defaultDir = '';
  final Set<String> _dirs = <String>{};

  String? _selectedDir;
  String? _imageUrl;
  int? _totalMatched;
  String? _cdn;
  bool _loading = true;
  bool _offline = false;
  String _quote = randomCalmQuote();
  int _requestId = 0;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    try {
      _apiUrl = await ref.read(randomImageApiUrlProvider.future);
    } catch (_) {
      _apiUrl = SettingsService.defaultRandomImageApiUrl;
    }
    try {
      _defaultDir = await ref.read(randomImageDirProvider.future);
    } catch (_) {
      _defaultDir = '';
    }
    if (_defaultDir.isNotEmpty) {
      _dirs.add(_defaultDir);
    }
    if (mounted) {
      setState(() {});
    }
    await _refresh();
  }

  String _buildUrl(String? cdn) {
    var base = _apiUrl;
    if (base.endsWith('/')) {
      base = base.substring(0, base.length - 1);
    }
    final params = <String>['format=json'];
    if (cdn != null && cdn.isNotEmpty) {
      params.add('cdn=$cdn');
    }
    final dir = _selectedDir ?? _defaultDir;
    if (dir.isNotEmpty) {
      params.add('dir=${Uri.encodeComponent(dir)}');
    }
    return '$base?${params.join('&')}';
  }

  Future<_ImageResult?> _fetchImage(String? cdn) async {
    try {
      final resp = await http
          .get(Uri.parse(_buildUrl(cdn)))
          .timeout(const Duration(seconds: 8));
      if (resp.statusCode != 200) {
        return null;
      }
      final map = jsonDecode(resp.body) as Map<String, dynamic>;
      final url = map['url'] as String?;
      if (url == null || url.isEmpty) {
        return null;
      }
      final path = map['path'] as String? ?? '';
      final total = (map['totalMatched'] as num?)?.toInt() ?? 0;
      if (path.contains('/')) {
        final top = path.split('/').first;
        if (top.isNotEmpty) {
          _dirs.add(top);
        }
      }
      return _ImageResult(url: url, totalMatched: total);
    } catch (_) {
      return null;
    }
  }

  Future<void> _refresh() async {
    final id = ++_requestId;
    setState(() {
      _loading = true;
      _offline = false;
      _imageUrl = null;
      _totalMatched = null;
      _cdn = null;
    });
    await _tryLoad(id: id, cdn: null);
  }

  Future<void> _tryLoad({required int id, required String? cdn}) async {
    final result = await _fetchImage(cdn);
    if (!mounted || id != _requestId) {
      return;
    }
    if (result != null) {
      setState(() {
        _imageUrl = result.url;
        _totalMatched = result.totalMatched;
        _cdn = cdn;
        _loading = false;
        _offline = false;
      });
    } else if (cdn == null) {
      await _tryLoad(id: id, cdn: 'ghraw');
    } else {
      setState(() {
        _offline = true;
        _loading = false;
        _imageUrl = null;
        _quote = randomCalmQuote();
      });
    }
  }

  void _handleImageError() {
    if (!mounted || _offline || _imageUrl == null) {
      return;
    }
    if (_cdn == null) {
      setState(() {
        _imageUrl = null;
        _loading = true;
      });
      _tryLoad(id: _requestId, cdn: 'ghraw');
    } else {
      setState(() {
        _offline = true;
        _loading = false;
        _imageUrl = null;
        _quote = randomCalmQuote();
      });
    }
  }

  void _selectDir(String? dir) {
    if (_selectedDir == dir) {
      return;
    }
    setState(() => _selectedDir = dir);
    _refresh();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('静心')),
      body: ListView(
        padding: const EdgeInsets.all(AppDimens.pagePadding),
        children: [
          const Text('深呼吸，把注意力拉回当下', style: AppTextStyles.bodySecondary),
          const SizedBox(height: AppDimens.spacingMd),
          _buildCategoryChips(),
          const SizedBox(height: AppDimens.spacingMd),
          _buildMainArea(),
          const SizedBox(height: AppDimens.spacingMd),
          _buildChangeButton(),
        ],
      ),
    );
  }

  Widget _buildCategoryChips() {
    final dirs = _dirs.toList()..sort();
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _chip('全部', _selectedDir == null, () => _selectDir(null)),
          for (final d in dirs)
            _chip(d, _selectedDir == d, () => _selectDir(d)),
        ],
      ),
    );
  }

  Widget _chip(String label, bool selected, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.only(right: AppDimens.spacingSm),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onTap(),
        selectedColor: AppColors.primary,
        labelStyle: AppTextStyles.chipLabel.copyWith(
          color: selected ? Colors.white : AppColors.textPrimary,
        ),
        backgroundColor: AppColors.card,
        side: BorderSide(
          color: selected ? AppColors.primary : AppColors.divider,
        ),
        showCheckmark: false,
      ),
    );
  }

  Widget _buildMainArea() {
    return SizedBox(
      height: 440,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 450),
        child: _offline
            ? OfflineCalmCard(key: const ValueKey('offline'), quote: _quote)
            : (_imageUrl == null ? _loadingCard() : _imageCard()),
      ),
    );
  }

  Widget _loadingCard() {
    return Card(
      key: const ValueKey('loading'),
      color: AppColors.card,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimens.radiusCard),
      ),
      child: const Center(child: CircularProgressIndicator()),
    );
  }

  Widget _imageCard() {
    return Card(
      key: ValueKey(_imageUrl),
      color: AppColors.card,
      elevation: 0,
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimens.radiusCard),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          GestureDetector(
            onTap: _openViewer,
            child: Hero(
              tag: _imageUrl!,
              child: CachedNetworkImage(
                imageUrl: _imageUrl!,
                fit: BoxFit.cover,
                width: double.infinity,
                height: double.infinity,
                placeholder: (_, __) =>
                    const Center(child: CircularProgressIndicator()),
                errorWidget: (_, __, ___) {
                  WidgetsBinding.instance
                      .addPostFrameCallback((_) => _handleImageError());
                  return _imageErrorPlaceholder();
                },
              ),
            ),
          ),
          _imageInfoOverlay(),
        ],
      ),
    );
  }

  void _openViewer() {
    final url = _imageUrl;
    if (url == null) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ImageViewerScreen(imageUrl: url),
      ),
    );
  }

  Widget _imageErrorPlaceholder() {
    return Container(
      color: AppColors.background,
      alignment: Alignment.center,
      child: const Icon(
        Icons.image_outlined,
        color: AppColors.textHint,
        size: 48,
      ),
    );
  }

  Widget _imageInfoOverlay() {
    final total = _totalMatched;
    if (total == null || total <= 0) {
      return const SizedBox.shrink();
    }
    return Positioned(
      right: AppDimens.spacingMd,
      bottom: AppDimens.spacingMd,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppDimens.spacingSm,
          vertical: 4,
        ),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.35),
          borderRadius: BorderRadius.circular(AppDimens.radiusSmall),
        ),
        child: Text(
          '共 $total 张',
          style: AppTextStyles.hint.copyWith(color: Colors.white),
        ),
      ),
    );
  }

  Widget _buildChangeButton() {
    return FilledButton(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.primary,
        minimumSize: const Size.fromHeight(52),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimens.radiusCard),
        ),
      ),
      onPressed: _loading ? null : _refresh,
      child: Text(_loading ? '加载中…' : '换一张'),
    );
  }
}
