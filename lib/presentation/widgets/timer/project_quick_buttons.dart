import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../../utils/color_utils.dart';
import '../../../data/models/project.dart';
import '../../providers/projects_provider.dart';
import '../../providers/timer_provider.dart';
import '../neumorphic/neu_button.dart';

class ProjectQuickButtons extends ConsumerWidget {
  final VoidCallback? onProjectSelected;

  const ProjectQuickButtons({
    super.key,
    this.onProjectSelected,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final projectsState = ref.watch(projectsProvider);
    final favorites = projectsState.favoriteProjects;

    if (favorites.isEmpty) {
      return const _EmptyFavoritesMessage();
    }

    return SizedBox(
      height: 120,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: favorites.length,
        separatorBuilder: (_, __) => const SizedBox(width: 16),
        itemBuilder: (context, index) {
          final project = favorites[index];
          return _ProjectQuickButton(
            project: project,
            onTap: () {
              ref.read(timerProvider.notifier).startTimer(
                    projectId: project.id,
                  );
              onProjectSelected?.call();
            },
          );
        },
      ),
    );
  }
}

class _ProjectQuickButton extends StatelessWidget {
  final Project project;
  final VoidCallback onTap;

  const _ProjectQuickButton({
    required this.project,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final projectColor = ColorUtils.parseHexColor(project.color);

    return NeuButton(
      onPressed: onTap,
      padding: const EdgeInsets.all(16),
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        width: 100,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: projectColor,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.play_arrow,
                color: projectColor.contrasting,
                size: 24,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              project.name,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            if (project.clientName != null) ...[
              const SizedBox(height: 2),
              Text(
                project.clientName!,
                style: const TextStyle(
                  fontSize: 10,
                  color: AppColors.textSecondary,
                ),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _EmptyFavoritesMessage extends StatelessWidget {
  const _EmptyFavoritesMessage();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 120,
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.star_border,
              size: 32,
              color: AppColors.textMuted,
            ),
            SizedBox(height: 8),
            Text(
              'No favorite projects',
              style: TextStyle(
                fontSize: 14,
                color: AppColors.textSecondary,
              ),
            ),
            SizedBox(height: 4),
            Text(
              'Add favorites in Settings',
              style: TextStyle(
                fontSize: 12,
                color: AppColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ProjectGridButtons extends ConsumerWidget {
  final void Function(Project project)? onProjectSelected;

  const ProjectGridButtons({
    super.key,
    this.onProjectSelected,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final projectsState = ref.watch(projectsProvider);
    final favorites = projectsState.favoriteProjects;

    if (favorites.isEmpty) {
      return const _EmptyFavoritesMessage();
    }

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(20),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: 16,
        crossAxisSpacing: 16,
        childAspectRatio: 1,
      ),
      itemCount: favorites.length,
      itemBuilder: (context, index) {
        final project = favorites[index];
        return _ProjectGridButton(
          project: project,
          onTap: () => onProjectSelected?.call(project),
        );
      },
    );
  }
}

class _ProjectGridButton extends StatelessWidget {
  final Project project;
  final VoidCallback onTap;

  const _ProjectGridButton({
    required this.project,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final projectColor = ColorUtils.parseHexColor(project.color);

    return NeuButton(
      onPressed: onTap,
      padding: const EdgeInsets.all(12),
      borderRadius: BorderRadius.circular(16),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: projectColor,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            project.name,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
