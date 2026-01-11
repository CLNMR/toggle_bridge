import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../../data/models/time_entry.dart';
import '../../../data/models/project.dart';
import '../../../utils/color_utils.dart';
import '../../providers/projects_provider.dart';
import '../../providers/time_entries_provider.dart';
import '../neumorphic/neu_text_field.dart';
import '../neumorphic/neu_button.dart';

class TimeEntryEditMask extends ConsumerStatefulWidget {
  final TimeEntry entry;
  final VoidCallback onClose;

  const TimeEntryEditMask({
    super.key,
    required this.entry,
    required this.onClose,
  });

  @override
  ConsumerState<TimeEntryEditMask> createState() => _TimeEntryEditMaskState();
}

class _TimeEntryEditMaskState extends ConsumerState<TimeEntryEditMask> {
  late TextEditingController _descriptionController;
  late TextEditingController _projectSearchController;
  Project? _selectedProject;
  bool _showProjectSearch = false;

  @override
  void initState() {
    super.initState();
    _descriptionController = TextEditingController(text: widget.entry.description);
    _projectSearchController = TextEditingController();

    // Load current project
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
    }
  }

  @override
  void dispose() {
    _descriptionController.dispose();
    _projectSearchController.dispose();
    super.dispose();
  }

  void _onSave() {
    if (widget.entry.id == null) return;

    ref.read(timeEntriesProvider.notifier).updateEntry(
          entryId: widget.entry.id!,
          description: _descriptionController.text,
          projectId: _selectedProject?.id,
        );

    widget.onClose();
  }

  void _onProjectSelected(Project project) {
    setState(() {
      _selectedProject = project;
      _showProjectSearch = false;
      _projectSearchController.clear();
    });
    ref.read(projectsProvider.notifier).clearSearch();
  }

  @override
  Widget build(BuildContext context) {
    final projectsState = ref.watch(projectsProvider);
    final projectColor = _selectedProject != null
        ? ColorUtils.parseHexColor(_selectedProject!.color)
        : AppColors.textMuted;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColors.shadowDark.withValues(alpha: 0.3),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header
          Row(
            children: [
              const Text(
                'Edit Entry',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const Spacer(),
              IconButton(
                icon: const Icon(Icons.close, size: 20),
                onPressed: widget.onClose,
                color: AppColors.textSecondary,
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Description field
          NeuTextField(
            controller: _descriptionController,
            hintText: 'What are you working on?',
            prefixIcon: Icons.edit_note,
          ),

          const SizedBox(height: 12),

          // Project selection
          GestureDetector(
            onTap: () => setState(() => _showProjectSearch = !_showProjectSearch),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.backgroundDark,
                borderRadius: BorderRadius.circular(12),
              ),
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
                    child: Text(
                      _selectedProject?.displayName ?? 'Select Project',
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

          // Project search
          if (_showProjectSearch) ...[
            const SizedBox(height: 8),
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
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: projectsState.displayedProjects.length,
                itemBuilder: (context, index) {
                  final project = projectsState.displayedProjects[index];
                  final color = ColorUtils.parseHexColor(project.color);

                  return InkWell(
                    onTap: () => _onProjectSelected(project),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 8,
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

          const SizedBox(height: 16),

          // Save button
          NeuButton(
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
        ],
      ),
    );
  }
}
