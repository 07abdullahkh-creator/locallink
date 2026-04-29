// lib/features/discovery/devices_screen.dart
import 'dart:async';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:open_file/open_file.dart';
import 'package:provider/provider.dart';
import '../../core/app_state.dart';
import '../../core/models/device.dart';
import '../../core/models/transfer.dart';
import '../../shared/theme/app_theme.dart';
import '../messages/chat_screen.dart';

class DevicesScreen extends StatefulWidget {
  const DevicesScreen({super.key});

  @override
  State<DevicesScreen> createState() => _DevicesScreenState();
}

class _DevicesScreenState extends State<DevicesScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseCtrl;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final peers =
        context.watch<AppState>().discoveryService.peerList;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          _buildAppBar(state),
          SliverToBoxAdapter(child: _buildRadarSection(peers)),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
              child: Row(
                children: [
                  Text(
                    'NEARBY DEVICES',
                    style: TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.5,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppTheme.accent.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${peers.length}',
                      style: const TextStyle(
                          color: AppTheme.accent,
                          fontSize: 11,
                          fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ),
          ),
          peers.isEmpty
              ? SliverFillRemaining(child: _buildEmptyState())
              : SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (ctx, i) => _DeviceCard(device: peers[i]),
                    childCount: peers.length,
                  ),
                ),
        ],
      ),
    );
  }

  SliverAppBar _buildAppBar(AppState state) {
    return SliverAppBar(
      expandedHeight: 0,
      floating: true,
      snap: true,
      backgroundColor: AppTheme.surface,
      title: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: AppTheme.accent,
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(Icons.link_rounded,
                color: Color(0xFF001A0F), size: 18),
          ),
          const SizedBox(width: 10),
          const Text('LocalLink'),
        ],
      ),
      actions: [
        Container(
          margin: const EdgeInsets.only(right: 16),
          padding:
              const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: AppTheme.online.withOpacity(0.15),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
                color: AppTheme.online.withOpacity(0.3), width: 1),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedBuilder(
                animation: _pulseCtrl,
                builder: (_, __) => Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: AppTheme.online
                        .withOpacity(0.4 + 0.6 * _pulseCtrl.value),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              const SizedBox(width: 5),
              Text(
                state.localDevice?.name ?? 'This device',
                style: const TextStyle(
                  color: AppTheme.online,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildRadarSection(List<Device> peers) {
    return Container(
      height: 160,
      margin: const EdgeInsets.fromLTRB(20, 16, 20, 16),
      decoration: BoxDecoration(
        color: AppTheme.surfaceCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Background rings
            ...List.generate(
              3,
              (i) => AnimatedBuilder(
                animation: _pulseCtrl,
                builder: (_, __) => Container(
                  width: 60.0 + i * 50,
                  height: 60.0 + i * 50,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppTheme.accent
                          .withOpacity((0.15 - i * 0.04) *
                              (0.6 + 0.4 * _pulseCtrl.value)),
                      width: 1,
                    ),
                  ),
                ),
              ),
            ),
            // Center dot
            Container(
              width: 16,
              height: 16,
              decoration: const BoxDecoration(
                color: AppTheme.accent,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.my_location,
                  color: Color(0xFF001A0F), size: 10),
            ),
            // Device dots
            ...peers.asMap().entries.map((e) {
              final angle = (e.key / peers.length) * 3.14159 * 2;
              final r = 60.0;
              final dx = r * 0.9 * (e.key % 2 == 0 ? 1 : -0.7);
              final dy = r * 0.7 * (e.key % 3 == 0 ? -1 : 0.6);
              return Positioned(
                left: 80 + dx,
                top: 80 + dy - 20,
                child: _RadarDevice(device: e.value),
              );
            }),
            // Status text
            Positioned(
              bottom: 12,
              child: Text(
                peers.isEmpty
                    ? 'Scanning for devices...'
                    : '${peers.length} device${peers.length == 1 ? '' : 's'} found',
                style: TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.wifi_find_rounded,
              size: 56, color: AppTheme.textSecondary.withOpacity(0.4)),
          const SizedBox(height: 16),
          Text(
            'No devices found',
            style: TextStyle(
              color: AppTheme.textSecondary,
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Make sure other devices are on\nthe same Wi-Fi and have LocalLink open',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppTheme.textSecondary.withOpacity(0.6),
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}

class _RadarDevice extends StatelessWidget {
  final Device device;
  const _RadarDevice({required this.device});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: AppTheme.accentDark.withOpacity(0.2),
            shape: BoxShape.circle,
            border: Border.all(color: AppTheme.accent, width: 1.5),
          ),
          child: Center(
            child: Text(device.platformIcon,
                style: const TextStyle(fontSize: 12)),
          ),
        ),
        const SizedBox(height: 3),
        Text(
          device.name.split(' ').first,
          style: const TextStyle(
              color: AppTheme.textPrimary,
              fontSize: 9,
              fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}

// --------------- Device Card ---------------

class _DeviceCard extends StatelessWidget {
  final Device device;
  const _DeviceCard({required this.device});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _showActions(context),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              // Platform icon
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppTheme.surfaceElevated,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                      color: AppTheme.accent.withOpacity(0.2)),
                ),
                child: Center(
                  child: Text(device.platformIcon,
                      style: const TextStyle(fontSize: 22)),
                ),
              ),
              const SizedBox(width: 14),
              // Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      device.name,
                      style: const TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        Container(
                          width: 6,
                          height: 6,
                          decoration: const BoxDecoration(
                            color: AppTheme.online,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 5),
                        Text(
                          '${device.ip} · ${device.platformLabel}',
                          style: const TextStyle(
                            color: AppTheme.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              // Actions
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _ActionButton(
                    icon: Icons.chat_bubble_outline_rounded,
                    onTap: () => _openChat(context),
                  ),
                  const SizedBox(width: 8),
                  _ActionButton(
                    icon: Icons.upload_file_rounded,
                    accent: true,
                    onTap: () => _pickAndSend(context),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showActions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.surfaceCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _DeviceActionSheet(device: device),
    );
  }

  void _openChat(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChangeNotifierProvider.value(
          value: context.read<AppState>(),
          child: ChatScreen(device: device),
        ),
      ),
    );
  }

  void _pickAndSend(BuildContext context) async {
    final result = await FilePicker.platform.pickFiles(allowMultiple: false);
    if (result == null || result.files.isEmpty) return;
    final path = result.files.single.path;
    if (path == null) return;

    final state = context.read<AppState>();
    await state.sendFile(device, path);

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Sent ${result.files.single.name} to ${device.name}'),
          backgroundColor: AppTheme.surfaceElevated,
        ),
      );
    }
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final bool accent;

  const _ActionButton({
    required this.icon,
    required this.onTap,
    this.accent = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: accent
              ? AppTheme.accent
              : AppTheme.surfaceElevated,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(
          icon,
          size: 18,
          color: accent ? const Color(0xFF001A0F) : AppTheme.textSecondary,
        ),
      ),
    );
  }
}

// --------------- Device Action Sheet ---------------

class _DeviceActionSheet extends StatelessWidget {
  final Device device;
  const _DeviceActionSheet({required this.device});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Handle
          Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: AppTheme.textSecondary.withOpacity(0.3),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 20),
          // Device info
          Row(
            children: [
              Text(device.platformIcon,
                  style: const TextStyle(fontSize: 32)),
              const SizedBox(width: 14),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    device.name,
                    style: const TextStyle(
                      color: AppTheme.textPrimary,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    device.ip,
                    style: const TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 24),
          const Divider(),
          const SizedBox(height: 12),
          // Options
          _SheetOption(
            icon: Icons.upload_file_rounded,
            label: 'Send File',
            sub: 'Pick any file to send',
            onTap: () async {
              Navigator.pop(context);
              final result =
                  await FilePicker.platform.pickFiles(allowMultiple: false);
              if (result == null || result.files.single.path == null) return;
              if (context.mounted) {
                context
                    .read<AppState>()
                    .sendFile(device, result.files.single.path!);
              }
            },
          ),
          _SheetOption(
            icon: Icons.chat_bubble_outline_rounded,
            label: 'Send Message',
            sub: 'Text chat — no internet needed',
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ChangeNotifierProvider.value(
                    value: context.read<AppState>(),
                    child: ChatScreen(device: device),
                  ),
                ),
              );
            },
          ),
          _SheetOption(
            icon: Icons.folder_open_rounded,
            label: 'Send Multiple Files',
            sub: 'Pick and send multiple at once',
            onTap: () async {
              Navigator.pop(context);
              final result = await FilePicker.platform
                  .pickFiles(allowMultiple: true);
              if (result == null) return;
              for (final f in result.files) {
                if (f.path != null && context.mounted) {
                  await context.read<AppState>().sendFile(device, f.path!);
                }
              }
            },
          ),
        ],
      ),
    );
  }
}

class _SheetOption extends StatelessWidget {
  final IconData icon;
  final String label;
  final String sub;
  final VoidCallback onTap;

  const _SheetOption({
    required this.icon,
    required this.label,
    required this.sub,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: AppTheme.surfaceElevated,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: AppTheme.accent, size: 20),
      ),
      title: Text(label,
          style: const TextStyle(
              color: AppTheme.textPrimary, fontWeight: FontWeight.w600)),
      subtitle: Text(sub,
          style:
              const TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
      trailing: const Icon(Icons.chevron_right_rounded,
          color: AppTheme.textSecondary),
      onTap: onTap,
    );
  }
}
