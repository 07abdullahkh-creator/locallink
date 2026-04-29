// lib/features/transfer/transfers_screen.dart
import 'package:flutter/material.dart';
import 'package:open_file/open_file.dart';
import 'package:provider/provider.dart';
import '../../core/app_state.dart';
import '../../core/models/transfer.dart';
import '../../shared/theme/app_theme.dart';

class TransfersScreen extends StatelessWidget {
  const TransfersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final transfers = context.watch<AppState>().transfers;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Transfers'),
        actions: [
          if (transfers.isNotEmpty)
            TextButton(
              onPressed: () {},
              child: const Text('Clear all',
                  style: TextStyle(color: AppTheme.textSecondary)),
            ),
        ],
      ),
      body: transfers.isEmpty
          ? _buildEmpty()
          : ListView.builder(
              padding: const EdgeInsets.only(top: 8, bottom: 20),
              itemCount: transfers.length,
              itemBuilder: (_, i) => _TransferCard(item: transfers[i]),
            ),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.swap_horiz_rounded,
              size: 56, color: AppTheme.textSecondary.withOpacity(0.3)),
          const SizedBox(height: 16),
          const Text(
            'No transfers yet',
            style: TextStyle(color: AppTheme.textSecondary, fontSize: 16),
          ),
          const SizedBox(height: 8),
          Text(
            'Files you send or receive will appear here',
            style: TextStyle(
                color: AppTheme.textSecondary.withOpacity(0.6),
                fontSize: 13),
          ),
        ],
      ),
    );
  }
}

class _TransferCard extends StatelessWidget {
  final TransferItem item;
  const _TransferCard({required this.item});

  @override
  Widget build(BuildContext context) {
    final isOutgoing = item.direction == TransferDirection.sending;
    final isDone = item.status == TransferStatus.completed;
    final isFailed = item.status == TransferStatus.failed;
    final inProgress = item.status == TransferStatus.inProgress;

    Color statusColor = AppTheme.textSecondary;
    if (isDone) statusColor = AppTheme.online;
    if (isFailed) statusColor = AppTheme.danger;
    if (inProgress) statusColor = AppTheme.accent;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                // Direction icon
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: isOutgoing
                        ? AppTheme.accent.withOpacity(0.15)
                        : AppTheme.warning.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    isOutgoing
                        ? Icons.upload_rounded
                        : Icons.download_rounded,
                    color: isOutgoing ? AppTheme.accent : AppTheme.warning,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.fileName,
                        style: const TextStyle(
                          color: AppTheme.textPrimary,
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${isOutgoing ? 'To' : 'From'} ${item.peerName} · ${item.fileSizeFormatted}',
                        style: const TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                // Status badge
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (inProgress)
                        SizedBox(
                          width: 10,
                          height: 10,
                          child: CircularProgressIndicator(
                            strokeWidth: 1.5,
                            color: statusColor,
                          ),
                        )
                      else
                        Icon(
                          isDone
                              ? Icons.check_circle_rounded
                              : isFailed
                                  ? Icons.error_rounded
                                  : Icons.hourglass_top_rounded,
                          size: 10,
                          color: statusColor,
                        ),
                      const SizedBox(width: 4),
                      Text(
                        inProgress
                            ? '${(item.progress * 100).toStringAsFixed(0)}%'
                            : isDone
                                ? 'Done'
                                : isFailed
                                    ? 'Failed'
                                    : 'Waiting',
                        style: TextStyle(
                          color: statusColor,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            // Progress bar
            if (inProgress) ...[
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: item.progress,
                  backgroundColor: AppTheme.surfaceElevated,
                  valueColor:
                      const AlwaysStoppedAnimation<Color>(AppTheme.accent),
                  minHeight: 4,
                ),
              ),
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${item.transferredFormatted} / ${item.fileSizeFormatted}',
                    style: const TextStyle(
                        color: AppTheme.textSecondary, fontSize: 11),
                  ),
                  Text(
                    '${item.speedMbps.toStringAsFixed(1)} MB/s',
                    style: const TextStyle(
                        color: AppTheme.accent, fontSize: 11),
                  ),
                ],
              ),
            ],
            // Open file button
            if (isDone && !isOutgoing && item.savedPath != null) ...[
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton.icon(
                    onPressed: () => OpenFile.open(item.savedPath),
                    icon: const Icon(Icons.open_in_new_rounded,
                        size: 14, color: AppTheme.accent),
                    label: const Text('Open',
                        style: TextStyle(
                            color: AppTheme.accent, fontSize: 13)),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      backgroundColor: AppTheme.accent.withOpacity(0.08),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8)),
                    ),
                  ),
                ],
              ),
            ],
            // Error message
            if (isFailed && item.error != null) ...[
              const SizedBox(height: 8),
              Text(
                item.error!,
                style: const TextStyle(
                    color: AppTheme.danger, fontSize: 11),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
