import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../../data/models/time_entry.dart';
import '../../../data/models/project.dart';
import '../../../utils/time_utils.dart';
import '../../../utils/color_utils.dart';
import '../../providers/projects_provider.dart';
import '../../providers/time_entries_provider.dart';
import '../neumorphic/neu_button.dart';
import '../neumorphic/neu_text_field.dart';
import '../neumorphic/neu_container.dart';

class TimeEntryDetailPopup extends ConsumerStatefulWidget {
  final TimeEntry entry;

  const TimeEntryDetailPopup({
    super.key,
    required this.entry,
  });

  @override
  ConsumerState<TimeEntryDetailPopup> createState() => _TimeEntryDetailPopupState();
}

class _TimeEntryDetailPopupState extends ConsumerState<TimeEntryDetailPopup> {
  late TextEditingController _descriptionController;
  late TextEditingController _startTimeController;
  late TextEditingController _endTimeController;
  late TextEditingController _projectSearchController;
  Project? _selectedProject;
  DateTime _startTime = DateTime.now();
  DateTime? _endTime;
  bool _showProjectSearch = false;

  @override
  void initState() {
    super.initState();
    _startTime = widget.entry.start;
    _endTime = widget.entry.stop;

    _descriptionController = TextEditingController(text: widget.entry.description);
    _startTimeController = TextEditingController(text: TimeUtils.formatTime(_startTime));
    _endTimeController = TextEditingController(
      text: _endTime != null ? TimeUtils.formatTime(_endTime!) : '',
    );
    _projectSearchController = TextEditingController();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.entry.projectId != null) {
        _selectedProject = ref.read(projectsProvider).allProjects.firstWhere(
              (p) => p.id == widget.entry.projectId,
              orElse: () => Project(
                id: widget.entry.projectId!,
                workspaceId: widget.entry.workspaceId,
                name: widget.entry.projectName ?? 'Unknown',
                color: widget.entry.projectColor,
              ),
            );
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _descriptionController.dispose();
    _startTimeController.dispose();
    _endTimeController.dispose();
    _projectSearchController.dispose();
    super.dispose();
  }

  Future<void> _pickStartTime() async {
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_startTime),
    );

    if (time != null) {
      setState(() {
        _startTime = DateTime(
          _startTime.year,
          _startTime.month,
          _startTime.day,
          time.hour,
          time.minute,
        );
        _startTimeController.text = TimeUtils.formatTime(_startTime);
      });
    }
  }

  Future<void> _pickEndTime() async {
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_endTime ?? DateTime.now()),
    );

    if (time != null) {
      setState(() {
        final baseDate = _endTime ?? _startTime;
        _endTime = DateTime(
          baseDate.year,
          baseDate.month,
          baseDate.day,
          time.hour,
          time.minute,
        );
        _endTimeController.text = TimeUtils.formatTime(_endTime!);
      });
    }
  }

  void _onSave() {
    if (widget.entry.id == null) return;

    ref.read(timeEntriesProvider.notifier).updateEntry(
          entryId: widget.entry.id!,
          start: _startTime,
          stop: _endTime,
          description: _descriptionController.text,
          projectId: _selectedProject?.id,
        );

    Navigator.of(context).pop();
  }

  void _onDelete() {
    if (widget.entry.id == null) return;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Entry'),
        content: const Text('Are you sure you want to delete this time entry?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              ref.read(timeEntriesProvider.notifier).deleteEntry(widget.entry.id!);
              Navigator.of(context).pop();
              Navigator.of(context).pop();
            },
            child: const Text('Delete', style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final projectsState = ref.watch(projectsProvider);
    final projectColor = _selectedProject != null
        ? ColorUtils.parseHexColor(_selectedProject!.color)
        : AppColors.textMuted;

    return Dialog(
      backgroundColor: AppColors.background,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header
            Row(
              children: [
                const Text(
                  'Edit Time Entry',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.delete_outline, color: AppColors.error),
                  onPressed: _onDelete,
                ),
              ],
            ),

            const SizedBox(height: 24),

            // Time inputs
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Start',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      GestureDetector(
                        onTap: _pickStartTime,
                        child: NeuContainer(
                          padding: const EdgeInsets.all(14),
                          borderRadius: BorderRadius.circular(12),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.access_time,
                                size: 18,
                                color: AppColors.textSecondary,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                _startTimeController.text,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'End',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      GestureDetector(
                        onTap: _pickEndTime,
                        child: NeuContainer(
                          padding: const EdgeInsets.all(14),
                          borderRadius: BorderRadius.circular(12),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.access_time,
                                size: 18,
                                color: AppColors.textSecondary,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                _endTimeController.text.isNotEmpty
                                    ? _endTimeController.text
                                    : 'Running',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: _endTimeController.text.isNotEmpty
                                      ? AppColors.textPrimary
                                      : AppColors.timerActive,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 20),

            // Description
            NeuTextField(
              controller: _descriptionController,
              labelText: 'Description',
              hintText: 'What are you working on?',
              maxLines: 2,
            ),

            const SizedBox(height: 20),

            // Project selection
            const Text(
              'Project',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
            GestureDetector(
              onTap: () => setState(() => _showProjectSearch = !_showProjectSearch),
              child: NeuContainer(
                padding: const EdgeInsets.all(14),
                borderRadius: BorderRadius.circular(12),
                child: Row(
                  children: [
                    Container(
                      width: 14,
                      height: 14,
                      decoration: BoxDecoration(
                        color: projectColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        _selectedProject?.displayName ?? 'No Project',
                        style: TextStyle(
                          fontSize: 14,
                          color: _selectedProject != null
                              ? AppColors.textPrimary
                              : AppColors.textMuted,
                        ),
                      ),
                    ),
                    Icon(
                      _showProjectSearch
                          ? Icons.keyboard_arrow_up
                          : Icons.keyboard_arrow_down,
                      color: AppColors.textSecondary,
                    ),
                  ],
                ),
              ),
            ),

            if (_showProjectSearch) ...[
              const SizedBox(height: 12),
              NeuTextField(
                controller: _projectSearchController,
                hintText: 'Search projects...',
                prefixIcon: Icons.search,
                autofocus: true,
                onChanged: (value) {
                  ref.read(projectsProvider.notifier).search(value);
                },
              ),
              const SizedBox(height: 8),
              Container(
                constraints: const BoxConstraints(maxHeight: 150),
                decoration: BoxDecoration(
                  color: AppColors.backgroundDark,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: ListView.builder(
                  shrinkWrap: true,
                  padding: const EdgeInsets.all(8),
                  itemCount: projectsState.displayedProjects.length,
                  itemBuilder: (context, index) {
                    final project = projectsState.displayedProjects[index];
                    final color = ColorUtils.parseHexColor(project.color);

                    return InkWell(
                      onTap: () {
                        setState(() {
                          _selectedProject = project;
                          _showProjectSearch = false;
                          _projectSearchController.clear();
                        });
                        ref.read(projectsProvider.notifier).clearSearch();
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 10,
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 10,
                              height: 10,
                              decoration: BoxDecoration(
                                color: color,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                project.displayName,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],

            const SizedBox(height: 24),

            // Actions
            Row(
              children: [
                Expanded(
                  child: NeuButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text(
                      'Cancel',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: NeuButton(
                    onPressed: _onSave,
                    color: AppColors.accent,
                    child: const Text(
                      'Save',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

void showTimeEntryDetailPopup(BuildContext context, TimeEntry entry) {
  showDialog(
    context: context,
    builder: (context) => TimeEntryDetailPopup(entry: entry),
  );
}
