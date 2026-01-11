import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../../utils/color_utils.dart';
import '../../../data/models/project.dart';
import '../../providers/projects_provider.dart';
import '../neumorphic/neu_card.dart';
import '../neumorphic/neu_button.dart';
import '../neumorphic/neu_text_field.dart';

class FavoriteProjects extends ConsumerStatefulWidget {
  const FavoriteProjects({super.key});

  @override
  ConsumerState<FavoriteProjects> createState() => _FavoriteProjectsState();
}

class _FavoriteProjectsState extends ConsumerState<FavoriteProjects> {
  bool _isExpanded = false;
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final projectsState = ref.watch(projectsProvider);
    final favorites = projectsState.favoriteProjects;

    return NeuCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          GestureDetector(
            onTap: () => setState(() => _isExpanded = !_isExpanded),
            behavior: HitTestBehavior.opaque,
            child: Row(
              children: [
                const Icon(
                  Icons.star,
                  color: AppColors.warning,
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'Favorite Projects',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                Text(
                  '${favorites.length}',
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  _isExpanded ? Icons.expand_less : Icons.expand_more,
                  color: AppColors.textSecondary,
                ),
              ],
            ),
          ),

          if (_isExpanded) ...[
            const SizedBox(height: 16),

            // Favorites list
            if (favorites.isNotEmpty) ...[
              const Text(
                'Drag to reorder',
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 8),
              ReorderableListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: favorites.length,
                itemBuilder: (context, index) {
                  final project = favorites[index];
                  return _FavoriteProjectItem(
                    key: Key('fav_${project.id}'),
                    project: project,
                    onRemove: () {
                      ref.read(projectsProvider.notifier).toggleFavorite(project.id);
                    },
                  );
                },
                onReorder: (oldIndex, newIndex) {
                  ref.read(projectsProvider.notifier).reorderFavorites(
                        oldIndex,
                        newIndex,
                      );
                },
              ),
              const Divider(height: 24),
            ],

            // Add favorites
            const Text(
              'Add to favorites',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),

            NeuTextField(
              controller: _searchController,
              hintText: 'Search projects...',
              prefixIcon: Icons.search,
              onChanged: (value) {
                ref.read(projectsProvider.notifier).search(value);
              },
            ),

            const SizedBox(height: 12),

            // Available projects
            Container(
              constraints: const BoxConstraints(maxHeight: 200),
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: projectsState.displayedProjects.length,
                itemBuilder: (context, index) {
                  final project = projectsState.displayedProjects[index];
                  if (project.isFavorite) return const SizedBox.shrink();

                  return _AddFavoriteItem(
                    project: project,
                    onAdd: () {
                      ref.read(projectsProvider.notifier).toggleFavorite(project.id);
                    },
                  );
                },
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _FavoriteProjectItem extends StatelessWidget {
  final Project project;
  final VoidCallback onRemove;

  const _FavoriteProjectItem({
    super.key,
    required this.project,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final color = ColorUtils.parseHexColor(project.color);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.backgroundDark,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.drag_handle,
            size: 20,
            color: AppColors.textMuted,
          ),
          const SizedBox(width: 8),
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              color: color,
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
          IconButton(
            icon: const Icon(Icons.remove_circle_outline),
            color: AppColors.error,
            iconSize: 20,
            onPressed: onRemove,
          ),
        ],
      ),
    );
  }
}

class _AddFavoriteItem extends StatelessWidget {
  final Project project;
  final VoidCallback onAdd;

  const _AddFavoriteItem({
    required this.project,
    required this.onAdd,
  });

  @override
  Widget build(BuildContext context) {
    final color = ColorUtils.parseHexColor(project.color);

    return InkWell(
      onTap: onAdd,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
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
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    project.name,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  if (project.clientName != null)
                    Text(
                      project.clientName!,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondary,
                      ),
                    ),
                ],
              ),
            ),
            const Icon(
              Icons.add_circle_outline,
              color: AppColors.accent,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}

class SyncProjectsButton extends ConsumerWidget {
  const SyncProjectsButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final projectsState = ref.watch(projectsProvider);

    return NeuButton(
      onPressed: projectsState.isLoading
          ? null
          : () {
              ref.read(projectsProvider.notifier).syncProjects();
            },
      isEnabled: !projectsState.isLoading,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (projectsState.isLoading)
            const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.accent,
              ),
            )
          else
            const Icon(Icons.sync, size: 18, color: AppColors.accent),
          const SizedBox(width: 8),
          Text(
            projectsState.isLoading ? 'Syncing...' : 'Sync Projects',
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppColors.accent,
            ),
          ),
        ],
      ),
    );
  }
}
