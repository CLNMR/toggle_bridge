import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../../utils/time_utils.dart';
import '../../providers/settings_provider.dart';
import '../../providers/sync_provider.dart';
import '../neumorphic/neu_card.dart';
import '../neumorphic/neu_button.dart';

class ApiStatusDisplay extends ConsumerWidget {
  const ApiStatusDisplay({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsStateProvider);
    final apiStats = settings.apiStats;
    final syncStatus = settings.syncStatus;
    final isOnline = ref.watch(isOnlineProvider);

    return NeuCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              Icon(
                isOnline ? Icons.wifi : Icons.wifi_off,
                color: isOnline ? AppColors.success : AppColors.error,
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'API Status',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: isOnline
                      ? AppColors.success.withValues(alpha: 0.15)
                      : AppColors.error.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  isOnline ? 'Online' : 'Offline',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: isOnline ? AppColors.success : AppColors.error,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Stats
          _StatRow(
            label: 'Requests (last min)',
            value: '${apiStats.requestsInLastMinute}',
            icon: Icons.query_stats,
          ),
          if (apiStats.remainingQuota != null)
            _StatRow(
              label: 'Remaining quota',
              value: '${apiStats.remainingQuota}',
              icon: Icons.data_usage,
              valueColor: apiStats.remainingQuota! < 10
                  ? AppColors.warning
                  : AppColors.textPrimary,
            ),
          if (apiStats.quotaResetsInSeconds != null)
            _StatRow(
              label: 'Quota resets in',
              value: '${apiStats.quotaResetsInSeconds}s',
              icon: Icons.timer,
            ),
          _StatRow(
            label: 'Last request',
            value: TimeUtils.timeAgo(apiStats.lastRequestTime),
            icon: Icons.schedule,
          ),

          const Divider(height: 24),

          // Sync status
          Row(
            children: [
              Icon(
                syncStatus.isSyncing
                    ? Icons.sync
                    : syncStatus.hasPending
                        ? Icons.sync_problem
                        : Icons.sync_disabled,
                color: syncStatus.isSyncing
                    ? AppColors.accent
                    : syncStatus.hasPending
                        ? AppColors.warning
                        : AppColors.textMuted,
                size: 20,
              ),
              const SizedBox(width: 8),
              const Text(
                'Sync Queue',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          _StatRow(
            label: 'Pending operations',
            value: '${syncStatus.pendingCount}',
            icon: Icons.pending_actions,
            valueColor: syncStatus.pendingCount > 0
                ? AppColors.warning
                : AppColors.textPrimary,
          ),
          _StatRow(
            label: 'Failed operations',
            value: '${syncStatus.failedCount}',
            icon: Icons.error_outline,
            valueColor: syncStatus.failedCount > 0
                ? AppColors.error
                : AppColors.textPrimary,
          ),
          if (syncStatus.lastSyncTime != null)
            _StatRow(
              label: 'Last sync',
              value: TimeUtils.timeAgo(syncStatus.lastSyncTime!),
              icon: Icons.update,
            ),

          if (syncStatus.hasFailed) ...[
            const SizedBox(height: 16),
            NeuButton(
              onPressed: () {
                ref.read(syncServiceProvider).retryFailedOperations();
              },
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.refresh, size: 18, color: AppColors.accent),
                  SizedBox(width: 8),
                  Text(
                    'Retry Failed',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.accent,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _StatRow extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color? valueColor;

  const _StatRow({
    required this.label,
    required this.value,
    required this.icon,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icon, size: 16, color: AppColors.textMuted),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: valueColor ?? AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class OfflineBanner extends ConsumerWidget {
  const OfflineBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isOnline = ref.watch(isOnlineProvider);
    final syncStatus = ref.watch(syncStatusProvider);

    if (isOnline && !syncStatus.hasPending) {
      return const SizedBox.shrink();
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: isOnline ? AppColors.warning : AppColors.error,
      child: SafeArea(
        bottom: false,
        child: Row(
          children: [
            Icon(
              isOnline ? Icons.sync_problem : Icons.wifi_off,
              color: Colors.white,
              size: 18,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                isOnline
                    ? '${syncStatus.pendingCount} changes pending sync'
                    : 'You are offline. Changes will sync when connected.',
                style: const TextStyle(
                  fontSize: 12,
                  color: Colors.white,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            if (isOnline && syncStatus.hasPending)
              TextButton(
                onPressed: () {
                  ref.read(syncServiceProvider).syncPendingOperations();
                },
                child: const Text(
                  'Sync Now',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
