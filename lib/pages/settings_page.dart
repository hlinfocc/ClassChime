import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app_state.dart';
import '../models/lesson.dart';
import '../models/timetable.dart';
import '../services/app_paths.dart';
import '../services/tts_service.dart';
import '../theme.dart';
import '../utils/time_utils.dart';
import '../widgets/common.dart';
import '../widgets/lesson_editor.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  int _tab = 0;
  String? _selectedId;

  Timetable? _resolveSelected(AppState state) {
    final id = _selectedId ?? state.currentTimetableId;
    if (id != null) {
      for (final timetable in state.timetables) {
        if (timetable.id == id) return timetable;
      }
    }
    return state.timetables.isNotEmpty ? state.timetables.first : null;
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final selected = _resolveSelected(state);

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFFF6F8FE), Color(0xFFEEF2FB)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeader(state),
                const SizedBox(height: 16),
                _buildTabBar(),
                const SizedBox(height: 16),
                Expanded(
                  child: _tab == 0
                      ? _buildTimetableTab(state, selected)
                      : _buildPreferencesTab(state),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(AppState state) {
    return Row(
      children: [
        InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => Navigator.of(context).pop(),
          child: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE3E9F4)),
            ),
            child: const Icon(
              Icons.arrow_back_rounded,
              size: 19,
              color: AppColors.textPrimary,
            ),
          ),
        ),
        const SizedBox(width: 14),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: const [
            Text(
              '设置',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
            ),
            SizedBox(height: 2),
            Text(
              '周课表、单双周与运行偏好',
              style: TextStyle(fontSize: 11.5, color: AppColors.textFaint),
            ),
          ],
        ),
        const Spacer(),
        StatusPill(
          label: state.isRunning ? '正在守候打铃' : '打铃已暂停',
          color: state.isRunning ? AppColors.success : AppColors.textSecondary,
          icon: state.isRunning
              ? Icons.play_circle_fill_rounded
              : Icons.pause_circle_filled_rounded,
        ),
        const SizedBox(width: 10),
        OutlinedButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('完成'),
        ),
      ],
    );
  }

  Widget _buildTabBar() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFE9EEF9),
        borderRadius: BorderRadius.circular(13),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _tabItem(0, Icons.calendar_month_rounded, '周课表'),
          _tabItem(1, Icons.settings_suggest_rounded, '运行偏好'),
        ],
      ),
    );
  }

  Widget _tabItem(int index, IconData icon, String label) {
    final active = _tab == index;
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: () => setState(() => _tab = index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
        decoration: BoxDecoration(
          color: active ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          boxShadow: active
              ? const [
                  BoxShadow(
                    color: Color(0x0F1B2A4A),
                    blurRadius: 8,
                    offset: Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 16,
              color: active ? AppColors.primary : AppColors.textSecondary,
            ),
            const SizedBox(width: 7),
            Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: active ? AppColors.textPrimary : AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 周课表
  // ---------------------------------------------------------------------------

  Widget _buildTimetableTab(AppState state, Timetable? selected) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          width: 264,
          child: _TimetableList(
            state: state,
            selectedId: selected?.id,
            onSelect: (timetable) {
              setState(() => _selectedId = timetable.id);
              state.selectTimetable(timetable.id);
            },
            onAdd: () => _addTimetable(state),
            onReorder: (oldIndex, newIndex) =>
                state.reorderTimetable(oldIndex, newIndex),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: selected == null
              ? SectionCard(
                  child: EmptyState(
                    icon: Icons.calendar_month_rounded,
                    title: '还没有课表',
                    subtitle: '创建第一份周课表，按周一至周日分别配置课程。',
                    action: FilledButton(
                      onPressed: () => _addTimetable(state),
                      child: const Text('新建课表'),
                    ),
                  ),
                )
              : _TimetableDetail(
                  state: state,
                  timetable: selected,
                  onRename: () => _renameTimetable(state, selected),
                  onAddLesson: (weekday) => _addLesson(state, selected, weekday),
                  onEditLesson: (lesson) => _editLesson(state, selected, lesson),
                  onDeleteLesson: (lesson) =>
                      _deleteLesson(state, selected, lesson),
                ),
        ),
      ],
    );
  }

  Widget _buildPreferencesTab(AppState state) {
    final totalLessons = state.timetables.expand((t) => t.lessons).length;

    return SingleChildScrollView(
      child: Column(
        children: [
          _TimeSyncCard(state: state),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  children: [
                    _PreferenceCard(
                      title: '运行与启动',
                      icon: Icons.power_settings_new_rounded,
                      children: [
                        _SwitchRow(
                          title: '跳过周末',
                          subtitle: '周六、周日不触发任何铃声',
                          value: state.skipWeekend,
                          onChanged: state.setSkipWeekend,
                        ),
                        _SwitchRow(
                          title: '开机自动启动',
                          subtitle: '写入当前用户启动项，开机静默运行',
                          value: state.launchAtStartupEnabled,
                          onChanged: state.setLaunchAtStartup,
                        ),
                        _SwitchRow(
                          title: '打铃铃声',
                          subtitle: '打铃时先播放铃声提示音',
                          value: state.bellEnabled,
                          onChanged: state.setBellEnabled,
                        ),
                        _SwitchRow(
                          title: '语音播报',
                          subtitle: '铃声之后朗读播报内容（关闭后仅通知）',
                          value: state.soundEnabled,
                          onChanged: state.setSoundEnabled,
                          last: true,
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    _PreferenceCard(
                      title: '语音与铃声',
                      icon: Icons.graphic_eq_rounded,
                      children: [
                        _InfoRow(
                          title: '语音引擎',
                          value: TtsService.hasChineseVoice
                              ? 'Windows 中文语音可用'
                              : '未检测到中文语音，将仅播放铃声',
                          valueColor: TtsService.hasChineseVoice
                              ? AppColors.success
                              : AppColors.warning,
                        ),
                        _InfoRow(
                          title: '播放顺序',
                          value: state.bellEnabled && state.soundEnabled
                              ? '先铃声，后语音播报'
                              : state.bellEnabled
                                  ? '仅播放铃声'
                                  : state.soundEnabled
                                      ? '仅语音播报'
                                      : '铃声与语音均已关闭',
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 6, 16, 14),
                          child: Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: state.testVoice,
                                  icon: const Icon(
                                    Icons.record_voice_over_rounded,
                                    size: 17,
                                  ),
                                  label: const Text('语音测试'),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: state.testBell,
                                  icon: const Icon(
                                    Icons.music_note_rounded,
                                    size: 17,
                                  ),
                                  label: const Text('铃声测试'),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  children: [
                    _PreferenceCard(
                      title: '节假日跳过',
                      icon: Icons.beach_access_rounded,
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                '添加的日期不会触发打铃，适用于法定节假日、校历特殊安排。',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: AppColors.textFaint,
                                  height: 1.5,
                                ),
                              ),
                              const SizedBox(height: 12),
                              if (state.holidays.isEmpty)
                                const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 8),
                                  child: Text(
                                    '暂无跳过日期',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                )
                              else
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    for (final date in state.holidays)
                                      InputChip(
                                        label: Text(date),
                                        deleteIcon: const Icon(
                                          Icons.close_rounded,
                                          size: 14,
                                        ),
                                        onDeleted: () =>
                                            state.removeHoliday(date),
                                        side: const BorderSide(
                                          color: Color(0xFFE3E9F4),
                                        ),
                                        backgroundColor: Colors.white,
                                        labelStyle: const TextStyle(
                                          fontSize: 11.5,
                                        ),
                                      ),
                                  ],
                                ),
                              const SizedBox(height: 12),
                              OutlinedButton.icon(
                                onPressed: () => _addHoliday(state),
                                icon: const Icon(
                                  Icons.add_rounded,
                                  size: 17,
                                ),
                                label: const Text('添加跳过日期'),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    _PreferenceCard(
                      title: '数据与关于',
                      icon: Icons.info_outline_rounded,
                      children: [
                        _InfoRow(
                          title: '课表数量',
                          value: '${state.timetables.length} 份',
                        ),
                        _InfoRow(
                          title: '课程总数',
                          value: '$totalLessons 节',
                        ),
                        _InfoRow(
                          title: '数据存储',
                          value: '程序目录 data，随程序整体迁移',
                        ),
                        _InfoRow(
                          title: '存储路径',
                          value: AppPaths.dataDirPath,
                        ),
                        _InfoRow(
                          title: '版本',
                          value: 'ClassChime 2.1.0',
                          last: true,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            decoration: BoxDecoration(
              color: const Color(0xFFEEF3FF),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.tips_and_updates_rounded,
                  size: 18,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    '提示：每份课表按周一至周日分别配置课程；每节课只需填上课时间，下课时间自动按课时时长计算；可按节标记单周/双周/全周。',
                    style: TextStyle(
                      fontSize: 11.5,
                      height: 1.6,
                      color: AppColors.textPrimary.withValues(alpha: 0.8),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 操作
  // ---------------------------------------------------------------------------

  Future<void> _addTimetable(AppState state) async {
    final name = await _promptText(
      title: '新建周课表',
      hint: '例如：常规周课表',
      confirmLabel: '创建',
    );
    if (name == null) return;
    final timetable = await state.addTimetable(name);
    setState(() => _selectedId = timetable.id);
  }

  Future<void> _renameTimetable(AppState state, Timetable timetable) async {
    final name = await _promptText(
      title: '重命名课表',
      hint: '课表名称',
      confirmLabel: '保存',
      initial: timetable.name,
    );
    if (name == null) return;
    await state.renameTimetable(timetable, name);
  }

  Future<void> _addLesson(
    AppState state,
    Timetable timetable,
    int weekday,
  ) async {
    final lesson = await showDialog<Lesson>(
      context: context,
      builder: (_) => LessonEditorDialog(
        initialWeekday: weekday,
        defaultDuration: timetable.defaultDuration,
        existingLessons: timetable.lessonsOfDay(weekday),
      ),
    );
    if (lesson == null) return;
    await state.addLesson(timetable, lesson);
    _toast('已添加 周${weekdayShort(lesson.weekday)} 第 ${lesson.index} 节');
  }

  Future<void> _editLesson(
    AppState state,
    Timetable timetable,
    Lesson lesson,
  ) async {
    final updated = await showDialog<Lesson>(
      context: context,
      builder: (_) => LessonEditorDialog(
        initial: lesson,
        defaultDuration: timetable.defaultDuration,
      ),
    );
    if (updated == null) return;
    await state.updateLesson(timetable, updated);
    _toast('已保存修改');
  }

  Future<void> _deleteLesson(
    AppState state,
    Timetable timetable,
    Lesson lesson,
  ) async {
    final confirmed = await _confirm(
      title: '删除课程',
      message:
          '确定删除 周${weekdayShort(lesson.weekday)} 第 ${lesson.index} 节吗？',
    );
    if (confirmed != true) return;
    await state.deleteLesson(timetable, lesson);
    _toast('已删除');
  }

  Future<void> _addHoliday(AppState state) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 2),
      helpText: '选择需要跳过的日期',
    );
    if (picked == null) return;
    await state.addHoliday(picked);
    _toast('已添加 ${dateKey(picked)}');
  }

  Future<String?> _promptText({
    required String title,
    required String hint,
    required String confirmLabel,
    String initial = '',
  }) async {
    final controller = TextEditingController(text: initial);
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: controller,
          autofocus: true,
          onSubmitted: (value) => Navigator.of(context).pop(value.trim()),
          decoration: InputDecoration(hintText: hint),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.of(context).pop(controller.text.trim()),
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
    controller.dispose();
    if (result == null || result.isEmpty) return null;
    return result;
  }

  Future<bool?> _confirm({
    required String title,
    required String message,
    bool danger = false,
  }) {
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message, style: const TextStyle(height: 1.6)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: danger
                ? FilledButton.styleFrom(backgroundColor: AppColors.danger)
                : null,
            child: const Text('确定删除'),
          ),
        ],
      ),
    );
  }

  void _toast(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          duration: const Duration(seconds: 2),
          width: 280,
        ),
      );
  }
}

// -----------------------------------------------------------------------------
// 课表列表
// -----------------------------------------------------------------------------

class _TimetableList extends StatelessWidget {
  const _TimetableList({
    required this.state,
    required this.selectedId,
    required this.onSelect,
    required this.onAdd,
    required this.onReorder,
  });

  final AppState state;
  final String? selectedId;
  final ValueChanged<Timetable> onSelect;
  final VoidCallback onAdd;
  final void Function(int oldIndex, int newIndex) onReorder;

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      padding: const EdgeInsets.fromLTRB(14, 16, 14, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Row(
              children: [
                const Text(
                  '课表',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                ),
                const SizedBox(width: 6),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0F4FE),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    '${state.timetables.length}',
                    style: const TextStyle(
                      fontSize: 10.5,
                      color: AppColors.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const Spacer(),
                InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: onAdd,
                  child: Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: const Color(0xFFF0F4FE),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.add_rounded,
                      size: 17,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: state.timetables.isEmpty
                ? EmptyState(
                    icon: Icons.playlist_add_rounded,
                    title: '暂未配置',
                    subtitle: '点击右上角 + 新建周课表',
                    action: OutlinedButton(
                      onPressed: onAdd,
                      child: const Text('新建'),
                    ),
                  )
                : ReorderableListView.builder(
                    buildDefaultDragHandles: false,
                    itemCount: state.timetables.length,
                    onReorder: onReorder,
                    itemBuilder: (context, index) {
                      final timetable = state.timetables[index];
                      final selected = timetable.id == selectedId;
                      final active =
                          timetable.id == state.currentTimetableId;
                      return Padding(
                        key: ValueKey(timetable.id),
                        padding: const EdgeInsets.only(bottom: 6),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () => onSelect(timetable),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 150),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: selected
                                  ? const Color(0xFFEEF3FF)
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: selected
                                    ? const Color(0xFFC7D8FF)
                                    : Colors.transparent,
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 32,
                                  height: 32,
                                  decoration: BoxDecoration(
                                    color: selected
                                        ? Colors.white
                                        : const Color(0xFFF4F6FB),
                                    borderRadius: BorderRadius.circular(9),
                                  ),
                                  child: Icon(
                                    Icons.calendar_today_rounded,
                                    size: 15,
                                    color: selected
                                        ? AppColors.primary
                                        : AppColors.textSecondary,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        timetable.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: selected
                                              ? FontWeight.w700
                                              : FontWeight.w600,
                                          color: selected
                                              ? AppColors.primary
                                              : AppColors.textPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${timetable.lessons.length} 节课程',
                                        style: const TextStyle(
                                          fontSize: 10.5,
                                          color: AppColors.textFaint,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (active)
                                  Container(
                                    width: 6,
                                    height: 6,
                                    decoration: const BoxDecoration(
                                      color: AppColors.success,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                if (timetable.isDefault) ...[
                                  const SizedBox(width: 6),
                                  const Icon(
                                    Icons.star_rounded,
                                    size: 15,
                                    color: AppColors.warning,
                                  ),
                                ],
                                const SizedBox(width: 4),
                                ReorderableDragStartListener(
                                  index: index,
                                  child: const Icon(
                                    Icons.drag_indicator_rounded,
                                    size: 16,
                                    color: AppColors.textFaint,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: onAdd,
              icon: const Icon(Icons.add_rounded, size: 17),
              label: const Text('新建课表'),
            ),
          ),
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// 课表详情：周课表
// -----------------------------------------------------------------------------

class _TimetableDetail extends StatefulWidget {
  const _TimetableDetail({
    required this.state,
    required this.timetable,
    required this.onRename,
    required this.onAddLesson,
    required this.onEditLesson,
    required this.onDeleteLesson,
  });

  final AppState state;
  final Timetable timetable;
  final VoidCallback onRename;
  final void Function(int weekday) onAddLesson;
  final ValueChanged<Lesson> onEditLesson;
  final ValueChanged<Lesson> onDeleteLesson;

  @override
  State<_TimetableDetail> createState() => _TimetableDetailState();
}

class _TimetableDetailState extends State<_TimetableDetail> {
  int _weekday = 1;

  @override
  void initState() {
    super.initState();
    _weekday = DateTime.now().weekday;
  }

  @override
  Widget build(BuildContext context) {
    final timetable = widget.timetable;
    final lessons = timetable.lessonsOfDay(_weekday);
    final enabledCount = lessons.where((l) => l.enabled).length;

    return SectionCard(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            timetable.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        InkWell(
                          borderRadius: BorderRadius.circular(6),
                          onTap: widget.onRename,
                          child: const Padding(
                            padding: EdgeInsets.all(3),
                            child: Icon(
                              Icons.edit_rounded,
                              size: 15,
                              color: AppColors.textFaint,
                            ),
                          ),
                        ),
                        if (timetable.isDefault) ...[
                          const SizedBox(width: 8),
                          const StatusPill(
                            label: '默认课表',
                            color: AppColors.warning,
                            icon: Icons.star_rounded,
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      '默认课时 ${timetable.defaultDuration} 分钟 · '
                      '第一周 ${_firstWeekLabel(timetable)}',
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.textFaint,
                      ),
                    ),
                  ],
                ),
              ),
              TextButton.icon(
                onPressed: () => _editTableSettings(timetable),
                icon: const Icon(Icons.tune_rounded, size: 16),
                label: const Text('课表设置'),
              ),
              if (!timetable.isDefault)
                TextButton.icon(
                  onPressed: () async => widget.state
                      .setDefaultTimetable(timetable),
                  icon: const Icon(Icons.star_outline_rounded, size: 16),
                  label: const Text('设为默认'),
                ),
              const SizedBox(width: 4),
              _MiniIconButton(
                icon: Icons.delete_outline_rounded,
                color: AppColors.danger,
                tooltip: '删除课表',
                onTap: () async {
                  final confirmed = await showDialog<bool>(
                    context: context,
                    builder: (context) => AlertDialog(
                      title: const Text('删除课表'),
                      content: Text(
                        '确定删除课表「${timetable.name}」及其全部 ${timetable.lessons.length} 节课程吗？',
                        style: const TextStyle(height: 1.6),
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.of(context).pop(false),
                          child: const Text('取消'),
                        ),
                        FilledButton(
                          onPressed: () => Navigator.of(context).pop(true),
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.danger,
                          ),
                          child: const Text('确定删除'),
                        ),
                      ],
                    ),
                  );
                  if (confirmed == true && context.mounted) {
                    await widget.state.deleteTimetable(timetable);
                  }
                },
              ),
            ],
          ),
          const SizedBox(height: 12),
          _buildWeekdayTabs(),
          const SizedBox(height: 12),
          Expanded(
            child: lessons.isEmpty
                ? EmptyState(
                    icon: Icons.event_note_rounded,
                    title: '周${weekdayShort(_weekday)} 暂无课程',
                    subtitle: '添加一节课，只需填上课时间，下课时间自动计算。',
                    action: FilledButton.icon(
                      onPressed: () => widget.onAddLesson(_weekday),
                      icon: const Icon(Icons.add_rounded, size: 17),
                      label: const Text('添加课程'),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.only(bottom: 6),
                    itemCount: lessons.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 6),
                    itemBuilder: (context, index) {
                      final lesson = lessons[index];
                      return _EditableLessonRow(
                        lesson: lesson,
                        defaultDuration: timetable.defaultDuration,
                        onToggle: () =>
                            widget.state.toggleLesson(timetable, lesson),
                        onEdit: () => widget.onEditLesson(lesson),
                        onDelete: () => widget.onDeleteLesson(lesson),
                      );
                    },
                  ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              FilledButton.icon(
                onPressed: () => widget.onAddLesson(_weekday),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: Text('添加 周${weekdayShort(_weekday)} 课程'),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  '共 ${lessons.length} 节 · 已启用 $enabledCount 节',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textFaint,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _firstWeekLabel(Timetable t) {
    final start = t.firstWeekStart;
    if (start == null) return '未设置';
    return '${start.year}-${format2(start.month)}-${format2(start.day)}（周一）';
  }

  Widget _buildWeekdayTabs() {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F4FB),
        borderRadius: BorderRadius.circular(11),
      ),
      child: Row(
        children: [
          for (var w = 1; w <= 7; w++)
            Expanded(
              child: _weekdayTab(w),
            ),
        ],
      ),
    );
  }

  Widget _weekdayTab(int w) {
    final active = _weekday == w;
    final count = widget.timetable.lessonsOfDay(w).length;
    return InkWell(
      borderRadius: BorderRadius.circular(9),
      onTap: () => setState(() => _weekday = w),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: active ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
        ),
        child: Column(
          children: [
            Text(
              '周${weekdayShort(w)}',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: active ? AppColors.primary : AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 1),
            Text(
              '$count',
              style: TextStyle(
                fontSize: 10,
                color: active ? AppColors.primary : AppColors.textFaint,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _editTableSettings(Timetable timetable) async {
    final durationController =
        TextEditingController(text: timetable.defaultDuration.toString());
    DateTime? firstWeek = timetable.firstWeekStart;

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('课表设置'),
          content: SizedBox(
            width: 360,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    '默认课时时长（分钟）',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: durationController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    hintText: '如 45',
                  ),
                ),
                const SizedBox(height: 16),
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    '第一周起始（周一日期，用于计算单双周）',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: ctx,
                      initialDate: firstWeek ?? DateTime.now(),
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2100),
                      helpText: '选择第一周的周一',
                    );
                    if (picked != null) {
                      setDialogState(() {
                        final monday = picked.subtract(
                          Duration(days: picked.weekday - 1),
                        );
                        firstWeek = DateTime(
                            monday.year, monday.month, monday.day);
                      });
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 13),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF6F8FD),
                      borderRadius: BorderRadius.circular(12),
                      border:
                          Border.all(color: const Color(0xFFE3E9F4)),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.calendar_today_rounded,
                          size: 16,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            firstWeek == null
                                ? '未设置（按全周触发）'
                                : '${firstWeek!.year}-${format2(firstWeek!.month)}-${format2(firstWeek!.day)}',
                            style: const TextStyle(fontSize: 13),
                          ),
                        ),
                        TextButton(
                          onPressed: () => setDialogState(() => firstWeek = null),
                          child: const Text('清除'),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('取消'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('保存'),
            ),
          ],
        ),
      ),
    );

    if (result == true) {
      final mins = int.tryParse(durationController.text) ?? 40;
      await widget.state.setDefaultDuration(timetable, mins);
      await widget.state.setFirstWeekStart(timetable, firstWeek);
    }
    durationController.dispose();
  }
}

class _EditableLessonRow extends StatelessWidget {
  const _EditableLessonRow({
    required this.lesson,
    required this.defaultDuration,
    required this.onToggle,
    required this.onEdit,
    required this.onDelete,
  });

  final Lesson lesson;
  final int defaultDuration;
  final VoidCallback onToggle;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final end = lesson.endTime(defaultDuration);
    final name = lesson.name.isEmpty ? '第 ${lesson.index} 节' : lesson.name;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: lesson.enabled
            ? const Color(0xFFFAFBFE)
            : const Color(0xFFF6F7FA),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: const Color(0xFFEDF1F9)),
      ),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Center(
              child: Text(
                '${lesson.index}',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: lesson.enabled
                              ? AppColors.textPrimary
                              : AppColors.textSecondary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    StatusPill(
                      label: lesson.parity.short,
                      color: lesson.parity.color,
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  '${lesson.startTime} - $end'
                  '（${lesson.resolveDuration(defaultDuration)} 分钟）',
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.textFaint,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Transform.scale(
            scale: 0.78,
            child: Switch(
              value: lesson.enabled,
              onChanged: (_) => onToggle(),
              activeThumbColor: AppColors.primary,
            ),
          ),
          _MiniIconButton(
            icon: Icons.edit_outlined,
            tooltip: '编辑',
            onTap: onEdit,
          ),
          const SizedBox(width: 4),
          _MiniIconButton(
            icon: Icons.delete_outline_rounded,
            color: AppColors.danger,
            tooltip: '删除',
            onTap: onDelete,
          ),
        ],
      ),
    );
  }
}

class _MiniIconButton extends StatelessWidget {
  const _MiniIconButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.color = AppColors.textSecondary,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        borderRadius: BorderRadius.circular(9),
        onTap: onTap,
        child: Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(9),
            border: Border.all(color: const Color(0xFFE9EDF6)),
          ),
          child: Icon(icon, size: 16, color: color),
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// 偏好设置组件
// -----------------------------------------------------------------------------

class _PreferenceCard extends StatelessWidget {
  const _PreferenceCard({
    required this.title,
    required this.icon,
    required this.children,
  });

  final String title;
  final IconData icon;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      padding: const EdgeInsets.fromLTRB(0, 16, 0, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Row(
              children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: const Color(0xFFEEF3FF),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Icon(icon, size: 16, color: AppColors.primary),
                ),
                const SizedBox(width: 10),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          ...children,
        ],
      ),
    );
  }
}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
    this.last = false,
  });

  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;
  final bool last;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
      decoration: BoxDecoration(
        border: last
            ? null
            : const Border(
                bottom: BorderSide(color: Color(0xFFF1F4FA)),
              ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textFaint,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeThumbColor: AppColors.primary,
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.title,
    required this.value,
    this.valueColor = AppColors.textSecondary,
    this.last = false,
  });

  final String title;
  final String value;
  final Color valueColor;
  final bool last;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      decoration: BoxDecoration(
        border: last
            ? null
            : const Border(
                bottom: BorderSide(color: Color(0xFFF1F4FA)),
              ),
      ),
      child: Row(
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 12.5,
              color: AppColors.textSecondary,
            ),
          ),
          const Spacer(),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: valueColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
class _TimeSyncCard extends StatelessWidget {
  const _TimeSyncCard({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final result = state.lastTimeSync;
    return _PreferenceCard(
      title: '时间同步',
      icon: Icons.sync_rounded,
      children: [
        _SwitchRow(
          title: 'NTP 时间同步',
          subtitle: '启动时通过 NTP 获取时间，与本地不一致则改用 NTP 时间',
          value: state.timeSyncEnabled,
          onChanged: (value) => state.setTimeSyncEnabled(value),
        ),
        if (state.timeSyncEnabled)
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'NTP 服务器地址',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                _NtpServerEditor(
                  initialValue: state.ntpServer,
                  onSave: (value) => state.setNtpServer(value),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    OutlinedButton.icon(
                      onPressed: () => state.syncTimeNow(),
                      icon: const Icon(Icons.public_rounded, size: 16),
                      label: const Text('立即同步'),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        result == null ? '尚未同步' : result.message,
                        style: TextStyle(
                          fontSize: 11,
                          color: result == null
                              ? AppColors.textFaint
                              : (result.success
                                  ? (result.applied
                                      ? AppColors.warning
                                      : AppColors.success)
                                  : AppColors.danger),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                const Text(
                  '仅用于本程序的打铃与显示，不修改 Windows 系统时间。',
                  style: TextStyle(fontSize: 11, color: AppColors.textFaint),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _NtpServerEditor extends StatefulWidget {
  const _NtpServerEditor({required this.initialValue, required this.onSave});

  final String initialValue;
  final ValueChanged<String> onSave;

  @override
  State<_NtpServerEditor> createState() => _NtpServerEditorState();
}

class _NtpServerEditorState extends State<_NtpServerEditor> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialValue);
  }

  @override
  void didUpdateWidget(covariant _NtpServerEditor oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialValue != widget.initialValue &&
        _controller.text != widget.initialValue) {
      _controller.text = widget.initialValue;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: _controller,
            decoration: InputDecoration(
              filled: true,
              fillColor: const Color(0xFFF6F8FD),
              isDense: true,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
              hintText: '如 ntp.aliyun.com',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFE3E9F4)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFE3E9F4)),
              ),
            ),
            onSubmitted: (value) {
              final text = value.trim();
              if (text.isNotEmpty) widget.onSave(text);
            },
          ),
        ),
        const SizedBox(width: 10),
        OutlinedButton(
          onPressed: () {
            final text = _controller.text.trim();
            if (text.isNotEmpty) widget.onSave(text);
          },
          child: const Text('保存'),
        ),
      ],
    );
  }
}