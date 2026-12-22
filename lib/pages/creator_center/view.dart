import 'dart:convert';

import 'package:PiliPlus/pages/creator_center/controller.dart';
import 'package:PiliPlus/utils/extension/get_ext.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:get/get.dart';

/// 创作中心页面：概览、趋势、稿件、合集、画像、收益、电磁力，以及受二次确认保护的写操作。
class CreatorCenterPage extends StatefulWidget {
  const CreatorCenterPage({super.key});

  @override
  State<CreatorCenterPage> createState() => _CreatorCenterPageState();
}

class _CreatorCenterPageState extends State<CreatorCenterPage> {
  final CreatorCenterController controller = Get.putOrFind(
    CreatorCenterController.new,
  );

  // 概览指标：展示名、总量字段、增量字段（增量可能为 null 或字符串）。
  static const _cells = <(String, String, String?)>[
    ('播放', 'total_click', 'incr_click'),
    ('新增粉丝', 'total_fans', 'incr_fans'),
    ('获赞', 'total_like', 'inc_like'),
    ('收藏', 'total_fav', 'inc_fav'),
    ('投币', 'total_coin', 'inc_coin'),
    ('评论', 'total_reply', 'incr_reply'),
    ('弹幕', 'total_dm', 'incr_dm'),
    ('分享', 'total_share', 'inc_share'),
    ('充电', 'total_elec', 'inc_elec'),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('创作中心'),
        actions: [
          IconButton(
            tooltip: '刷新',
            onPressed: controller.queryAll,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Obx(
        () {
          if (controller.loading.value) {
            return const Center(child: CircularProgressIndicator());
          }
          if (controller.errorMsg.value.isNotEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(controller.errorMsg.value),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: controller.queryAll,
                    child: const Text('重试'),
                  ),
                ],
              ),
            );
          }
          return RefreshIndicator(
            onRefresh: controller.queryAll,
            child: ListView(
              padding: const EdgeInsets.all(12),
              children: [
                _overviewCard(theme),
                _trendCard(theme),
                _rawCard(theme, '观众分布', controller.dist.value),
                _archivesCard(theme),
                _seasonsCard(theme),
                _rawCard(
                  theme,
                  '粉丝画像',
                  controller.portrayal.value,
                ),
                _rawCard(theme, '收益概览', controller.earnings.value),
                _rawCard(theme, '电磁力', controller.rating.value),
                _writeSection(theme),
              ],
            ),
          );
        },
      ),
    );
  }

  // ------------------------------------------------------------- 只读卡片

  Widget _overviewCard(ThemeData theme) {
    final data = controller.overview.value ?? const {};
    return _card(
      theme,
      title: '数据概览',
      child: GridView.count(
        crossAxisCount: 3,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        childAspectRatio: 2.2,
        children: _cells.map((c) {
          final total = data[c.$2] ?? '—';
          final inc = c.$3 == null ? null : data[c.$3];
          return Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text('$total', style: theme.textTheme.titleMedium),
              const SizedBox(height: 2),
              Text(
                inc == null || '$inc' == 'null'
                    ? c.$1
                    : '${c.$1}（+$inc）',
                style: theme.textTheme.bodySmall,
              ),
            ],
          );
        }).toList(),
      ),
    );
  }

  Widget _trendCard(ThemeData theme) {
    final list = controller.trendList.value ?? const [];
    if (list.isEmpty) return const SizedBox.shrink();
    final rows = list.reversed.take(14).toList().reversed;
    return _card(
      theme,
      title: '近 30 天播放趋势',
      child: SizedBox(
        height: 120,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: rows.map((e) {
            final inc = (e['total_inc'] as num?)?.toDouble() ?? 0;
            final max = list
                .map((x) => (x['total_inc'] as num?)?.toDouble() ?? 0)
                .fold<double>(0, (a, b) => a > b ? a : b);
            final h = max <= 0 ? 4.0 : 4.0 + 116 * inc / max;
            return Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text('${e['total_inc'] ?? ''}',
                        style: theme.textTheme.labelSmall),
                    Container(
                      height: h,
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primary,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _archivesCard(ThemeData theme) {
    final data = controller.archives.value;
    final audits = (data?['arc_audits'] as List?) ?? const [];
    if (audits.isEmpty) return const SizedBox.shrink();
    return _card(
      theme,
      title: '稿件（${audits.length}）',
      child: Column(
        children: audits.map((e) {
          final arc = e['Archive'] as Map?;
          final stat = e['stat'] as Map?;
          return ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            title: Text(arc?['title'] ?? '', maxLines: 1, overflow: TextOverflow.ellipsis),
            subtitle: Text(
              '播放 ${stat?['view'] ?? '-'} · 弹幕 ${stat?['danmaku'] ?? '-'} · '
              '评论 ${stat?['reply'] ?? '-'} · 收藏 ${stat?['favorite'] ?? '-'}',
              style: theme.textTheme.bodySmall,
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _seasonsCard(ThemeData theme) {
    final data = controller.seasons.value;
    final list = (data?['seasons'] as List?) ?? const [];
    if (list.isEmpty) return const SizedBox.shrink();
    return _card(
      theme,
      title: '合集（${list.length}）',
      child: Column(
        children: list.map((e) {
          final season = e['season'] as Map?;
          final id = season?['season_id'] ?? season?['id'];
          final sections = e['sections'] as Map?;
          final epCount = (sections?['sections'] as List?)?.length ??
              (e['episodes'] as List?)?.length ??
              0;
          return ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.playlist_play),
            title: Text(season?['title'] ?? '未命名合集'),
            subtitle: Text(
              '合集 ID：$id · 分 P：$epCount',
              style: theme.textTheme.bodySmall,
            ),
            trailing: IconButton(
              tooltip: '删除合集',
              icon: const Icon(Icons.delete_outline),
              onPressed: () => _confirmDeleteSeason(id),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _rawCard(ThemeData theme, String title, Map<String, dynamic>? data) {
    if (data == null) return const SizedBox.shrink();
    return _card(
      theme,
      title: title,
      child: Text(
        const JsonEncoder.withIndent('  ').convert(data),
        style: theme.textTheme.bodySmall?.copyWith(fontFamily: 'monospace'),
      ),
    );
  }

  Widget _card(ThemeData theme, {required String title, required Widget child}) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: theme.textTheme.titleMedium),
            const SizedBox(height: 10),
            child,
          ],
        ),
      ),
    );
  }

  // ------------------------------------------------------------- 写操作区域

  Widget _writeSection(ThemeData theme) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('写操作（需二次确认，仅本地启用单次调用）',
                style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Wrap(
              spacing: 10,
              children: [
                OutlinedButton.icon(
                  onPressed: _showCreateSeason,
                  icon: const Icon(Icons.add_box_outlined),
                  label: const Text('新建合集'),
                ),
                OutlinedButton.icon(
                  onPressed: _showDeleteDynamic,
                  icon: const Icon(Icons.motion_photos_off_outlined),
                  label: const Text('删除动态'),
                ),
                OutlinedButton.icon(
                  onPressed: _showDeleteArticle,
                  icon: const Icon(Icons.article_outlined),
                  label: const Text('删除专栏'),
                ),
                OutlinedButton.icon(
                  onPressed: _showUploadVideo,
                  icon: const Icon(Icons.cloud_upload_outlined),
                  label: const Text('上传视频'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showCreateSeason() async {
    final title = await _prompt('新建合集', '合集标题');
    if (title == null || title.isEmpty) return;
    final desc = await _prompt('合集简介（可留空）', '简介');
    await _runGuarded(
      () => controller.createSeason(title, desc: desc),
      '合集「$title」',
    );
  }

  Future<void> _confirmDeleteSeason(dynamic id) async {
    if (id == null) return;
    await _runGuarded(
      () => controller.deleteSeason(int.tryParse('$id') ?? 0),
      '合集 ID $id',
    );
  }

  Future<void> _showDeleteDynamic() async {
    final dynId = await _prompt('删除动态', '动态 ID（dyn_id_str）');
    if (dynId == null || dynId.isEmpty) return;
    await _runGuarded(
      () => controller.deleteDynamic(dynId),
      '动态 $dynId',
    );
  }

  Future<void> _showDeleteArticle() async {
    final cvid = await _prompt('删除专栏', '专栏 cvid');
    if (cvid == null || cvid.isEmpty) return;
    await _runGuarded(
      () => controller.deleteArticle(int.tryParse(cvid) ?? 0),
      '专栏 $cvid',
    );
  }

  Future<void> _showUploadVideo() async {
    final files = await FilePicker.pickFiles(type: FileType.video);
    final path = files.isEmpty ? null : files.first.path;
    if (path == null) return;
    final title = await _prompt('视频标题', '标题');
    if (title == null || title.isEmpty) return;
    final tidRaw = await _prompt('分区 tid（数字，默认 122）', 'tid', initial: '122');
    final tag = await _prompt('标签（逗号分隔）', '标签', initial: '综合');
    if (tag == null || tag.isEmpty) return;
    final tid = int.tryParse(tidRaw ?? '') ?? 122;
    await _runGuarded(
      () => controller.uploadArchive(filePath: path, title: title, tid: tid, tag: tag),
      '视频《$title》',
    );
  }

  /// 二次确认后调用写操作；取消或未确认时不发请求。
  Future<void> _runGuarded(Future<bool> Function() action, String label) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('确认执行写操作'),
        content: Text('即将对账号执行：$label。\n该操作不可撤销，确认继续？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('确认'),
          ),
        ],
      ),
    );
    if (ok != true) {
      SmartDialog.showToast('已取消');
      return;
    }
    await action();
  }

  Future<String?> _prompt(
    String title,
    String label, {
    String? initial,
  }) {
    final ctrl = TextEditingController(text: initial);
    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: ctrl,
          decoration: InputDecoration(labelText: label),
          maxLines: label.contains('简介') ? 3 : 1,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(ctrl.text.trim()),
            child: const Text('确定'),
          ),
        ],
      ),
    );
  }
}
