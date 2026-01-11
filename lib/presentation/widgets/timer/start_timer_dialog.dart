import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../../utils/time_utils.dart';
import '../../../utils/color_utils.dart';
import '../../../data/models/project.dart';
import '../../providers/projects_provider.dart';
import '../../providers/timer_provider.dart';
import '../neumorphic/neu_button.dart';
import '../neumorphic/neu_container.dart';
import '../neumorphic/neu_text_field.dart';

class StartTimerDialog extends ConsumerStatefulWidget {
  const StartTimerDialog({super.key});

  @override
  ConsumerState<StartTimerDialog> createState() => _StartTimerDialogState();
}

class _StartTimerDialogState extends ConsumerState<StartTimerDialog> {
  final _searchController = TextEditingController();
  final _timeController = TextEditingController();
  Project? _selectedProject;
  DateTime _startTime = DateTime.now();

  @override
  void initState() {
    super.initState();
    _timeController.text = TimeUtils.formatTime(_startTime);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _timeController.dispose();
    super.dispose();
  }

  void _onProjectSelected(Project project) {
    setState(() {
      _selectedProject = project;
      _searchController.text = project.displayName;
    });
    ref.read(projectsProvider.notifier).clearSearch();
  }

  void _onTimeChanged(String value) {
    final parsed = TimeUtils.parseTimeInput(value, DateTime.now());
    if (parsed.isBefore(DateTime.now())) {
      setState(() {
        _startTime = parsed;
      });
    }
  }

  Future<void> _pickTime() async {
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_startTime),
    );

    if (time != null) {
      final now = DateTime.now();
      final newTime = DateTime(now.year, now.month, now.day, time.hour, time.minute);

      if (newTime.isBefore(now)) {
        setState(() {
          _startTime = newTime;
          _timeController.text = TimeUtils.formatTime(_startTime);
        });
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Start time cannot be in the future')),
          );
        }
      }
    }
  }

  void _startTimer() {
    ref.read(timerProvider.notifier).startTimer(
          projectId: _selectedProject?.id,
          startTime: _startTime,
        );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final projectsState = ref.watch(projectsProvider);
    final searchResults = projectsState.displayedProjects;
    final showResults = _searchController.text.isNotEmpty &&
        _selectedProject == null &&
        searchResults.isNotEmpty;

    return Dialog(
      backgroundColor: AppColors.background,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Start Timer',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),

            // Project selection
            NeuTextField(
              controller: _searchController,
              labelText: 'Project',
              hintText: 'Search for a project...',
              prefixIcon: Icons.folder_outlined,
              onChanged: (value) {
                if (_selectedProject != null) {
                  setState(() => _selectedProject = null);
                }
                ref.read(projectsProvider.notifier).search(value);
              },
              suffixIcon: _selectedProject != null
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        setState(() {
                          _selectedProject = null;
                          _searchController.clear();
                        });
                        ref.read(projectsProvider.notifier).clearSearch();
                      },
                    )
                  : null,
            ),

            // Search results
            if (showResults)
              Container(
                constraints: const BoxConstraints(maxHeight: 200),
                margin: const EdgeInsets.only(top: 8),
                child: NeuInsetContainer(
                  borderRadius: BorderRadius.circular(12),
                  child: ListView.builder(
                    shrinkWrap: true,
                    padding: const EdgeInsets.all(8),
                    itemCount: searchResults.length,
                    itemBuilder: (context, index) {
                      final project = searchResults[index];
                      return _ProjectSearchItem(
                        project: project,
                        onTap: () => _onProjectSelected(project),
                      );
                    },
                  ),
                ),
              ),

            const SizedBox(height: 16),

            // Start time
            Row(
              children: [
                Expanded(
                  child: NeuTextField(
                    controller: _timeController,
                    labelText: 'Start Time',
                    hintText: 'HH:MM',
                    prefixIcon: Icons.access_time,
                    onChanged: _onTimeChanged,
                    onSubmitted: _onTimeChanged,
                  ),
                ),
                const SizedBox(width: 12),
                NeuIconButton(
                  icon: Icons.schedule,
                  onPressed: _pickTime,
                  size: 52,
                ),
              ],
            ),

            // Selected project preview
            if (_selectedProject != null) ...[
              const SizedBox(height: 16),
              _SelectedProjectPreview(project: _selectedProject!),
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
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: NeuButton(
                    onPressed: _startTimer,
                    color: AppColors.accent,
                    child: const Text(
                      'Start',
                      style: TextStyle(
                        fontSize: 16,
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

class _ProjectSearchItem extends StatelessWidget {
  final Project project;
  final VoidCallback onTap;

  const _ProjectSearchItem({
    required this.project,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final projectColor = ColorUtils.parseHexColor(project.color);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                color: projectColor,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    project.name,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  if (project.clientName != null)
                    Text(
                      project.clientName!,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SelectedProjectPreview extends StatelessWidget {
  final Project project;

  const _SelectedProjectPreview({required this.project});

  @override
  Widget build(BuildContext context) {
    final projectColor = ColorUtils.parseHexColor(project.color);

    return NeuContainer(
      padding: const EdgeInsets.all(12),
      borderRadius: BorderRadius.circular(12),
      child: Row(
        children: [
          Container(
            width: 16,
            height: 16,
            decoration: BoxDecoration(
              color: projectColor,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  project.name,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                if (project.clientName != null)
                  Text(
                    project.clientName!,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
              ],
            ),
          ),
          const Icon(
            Icons.check_circle,
            color: AppColors.success,
            size: 20,
          ),
        ],
      ),
    );
  }
}

void showStartTimerDialog(BuildContext context) {
  showDialog(
    context: context,
    builder: (context) => const StartTimerDialog(),
  );
}
