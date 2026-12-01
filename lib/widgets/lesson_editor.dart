import 'package:flutter/material.dart';

import '../models/lesson.dart';
import '../theme.dart';
import '../utils/time_utils.dart';

/// 新增 / 编辑一节课。
class LessonEditorDialog extends StatefulWidget {
  const LessonEditorDialog({
    super.key,
    this.initial,
    this.initialWeekday,
    this.defaultDuration = 40,
  });

  final Lesson? initial;

  /// 新增课程时预设的星期（1=周一 ... 7=周日），null 则用当天
  final int? initialWeekday;
  final int defaultDuration;

  @override
  State<LessonEditorDialog> createState() => _LessonEditorDialogState();
}

class _LessonEditorDialogState extends State<LessonEditorDialog> {
  late int _weekday;
  late int _index;
  late String _startTime;
  late WeekParity _parity;
  late TextEditingController _nameController;
  late TextEditingController _durationController;
  late TextEditingController _upMessageController;
  late TextEditingController _downMessageController;
  bool _useCustomDuration = false;

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    _weekday = initial?.weekday ?? widget.initialWeekday ?? DateTime.now().weekday;
    _index = initial?.index ?? 1;
    _startTime = initial?.startTime ?? '08:20';
    _parity = initial?.parity ?? WeekParity.both;
    _nameController = TextEditingController(text: initial?.name ?? '');
    _useCustomDuration = initial?.duration != null;
    _durationController = TextEditingController(
      text: (initial?.duration ?? widget.defaultDuration).toString(),
    );
    _upMessageController = TextEditingController(text: initial?.upMessage ?? '');
    _downMessageController =
        TextEditingController(text: initial?.downMessage ?? '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _durationController.dispose();
    _upMessageController.dispose();
    _downMessageController.dispose();
    super.dispose();
  }

  Future<void> _pickTime() async {
    final parts = _startTime.split(':');
    final initial = TimeOfDay(
      hour: int.tryParse(parts.first) ?? 8,
      minute: int.tryParse(parts.last) ?? 0,
    );
    final picked = await showTimePicker(
      context: context,
      initialTime: initial,
      initialEntryMode: TimePickerEntryMode.dial,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (picked == null) return;
    setState(() {
      _startTime =
          '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
    });
  }

  int get _resolvedDuration {
    if (!_useCustomDuration) return widget.defaultDuration;
    return int.tryParse(_durationController.text) ?? widget.defaultDuration;
  }

  void _save() {
    final duration = _useCustomDuration
        ? (int.tryParse(_durationController.text) ?? widget.defaultDuration)
        : null;
    final base = widget.initial;
    final lesson = Lesson(
      id: base?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
      weekday: _weekday,
      index: _index,
      startTime: _startTime,
      parity: _parity,
      duration: duration,
      name: _nameController.text.trim(),
      enabled: base?.enabled ?? true,
      upMessage: _upMessageController.text.trim(),
      downMessage: _downMessageController.text.trim(),
    );
    Navigator.of(context).pop(lesson);
  }

  @override
  Widget build(BuildContext context) {
    final endTime = addMinutes(_startTime, _resolvedDuration);
    return Dialog(
      insetPadding: const EdgeInsets.all(32),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(26, 24, 26, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: const Color(0xFFEEF3FF),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.edit_calendar_rounded,
                        size: 20,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      widget.initial == null ? '添加课程' : '编辑课程',
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded, size: 20),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: _buildField(
                        label: '星期',
                        child: DropdownButtonFormField<int>(
                          value: _weekday,
                          decoration: _inputDecoration(),
                          items: [
                            for (var w = 1; w <= 7; w++)
                              DropdownMenuItem(
                                value: w,
                                child: Text('周${weekdayShort(w)}'),
                              ),
                          ],
                          onChanged: (v) => setState(() => _weekday = v ?? 1),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildField(
                        label: '第几节',
                        child: DropdownButtonFormField<int>(
                          value: _index,
                          decoration: _inputDecoration(),
                          items: [
                            for (var i = 1; i <= 12; i++)
                              DropdownMenuItem(
                                value: i,
                                child: Text('第 $i 节'),
                              ),
                          ],
                          onChanged: (v) => setState(() => _index = v ?? 1),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                _buildField(
                  label: '上课时间',
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: _pickTime,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 15,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF6F8FD),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: const Color(0xFFE3E9F4),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.schedule_rounded,
                            size: 18,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 10),
                          Text(
                            _startTime,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                          const Spacer(),
                          Text(
                            '下课 $endTime',
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                _buildField(
                  label: '课时时长（分钟）',
                  child: Row(
                    children: [
                      Switch(
                        value: _useCustomDuration,
                        onChanged: (v) =>
                            setState(() => _useCustomDuration = v),
                        activeThumbColor: AppColors.primary,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: _useCustomDuration
                            ? TextField(
                                controller: _durationController,
                                keyboardType: TextInputType.number,
                                decoration: _inputDecoration().copyWith(
                                  hintText: '如 40',
                                ),
                                onChanged: (_) => setState(() {}),
                              )
                            : Text(
                                '使用课表默认 ${widget.defaultDuration} 分钟',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                _buildField(
                  label: '单双周',
                  child: Wrap(
                    spacing: 8,
                    children: [
                      for (final p in WeekParity.values)
                        ChoiceChip(
                          label: Text(p.label),
                          selected: _parity == p,
                          onSelected: (_) => setState(() => _parity = p),
                          selectedColor: p.color.withValues(alpha: 0.18),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                _buildField(
                  label: '课程名（可选）',
                  child: TextField(
                    controller: _nameController,
                    decoration: _inputDecoration().copyWith(
                      hintText: '如：高等数学',
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                _buildField(
                  label: '自定义上课播报标题（可选）',
                  child: TextField(
                    controller: _upMessageController,
                    decoration: _inputDecoration().copyWith(
                      hintText: '留空则用「课程名 上课」',
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                _buildField(
                  label: '自定义下课播报标题（可选）',
                  child: TextField(
                    controller: _downMessageController,
                    decoration: _inputDecoration().copyWith(
                      hintText: '留空则用「课程名 下课」',
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                Row(
                  children: [
                    const Icon(
                      Icons.info_outline_rounded,
                      size: 14,
                      color: AppColors.textFaint,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        '下课时间自动按上课时间 + 课时时长计算',
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppColors.textFaint,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('取消'),
                    ),
                    const SizedBox(width: 4),
                    FilledButton(
                      onPressed: _save,
                      child: Text(widget.initial == null ? '添加' : '保存'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration() => const InputDecoration(
        filled: true,
        fillColor: Color(0xFFF6F8FD),
        isDense: true,
        contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(12)),
          borderSide: BorderSide(color: Color(0xFFE3E9F4)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(12)),
          borderSide: BorderSide(color: Color(0xFFE3E9F4)),
        ),
      );

  Widget _buildField({required String label, required Widget child}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 8),
        child,
      ],
    );
  }
}