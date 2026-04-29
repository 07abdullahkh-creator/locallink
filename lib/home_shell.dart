// lib/home_shell.dart
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'core/app_state.dart';
import 'features/discovery/devices_screen.dart';
import 'features/messages/messages_screen.dart';
import 'features/transfer/transfers_screen.dart';
import 'shared/theme/app_theme.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tab = 0;

  static const _screens = [
    DevicesScreen(),
    TransfersScreen(),
    MessagesScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final pending = state.transfers
        .where((t) =>
            t.status == TransferStatus.inProgress ||
            t.status == TransferStatus.pending)
        .length;

    return Scaffold(
      body: IndexedStack(
        index: _tab,
        children: _screens,
      ),
      floatingActionButton: _tab == 0
          ? _SendFAB(state: state)
          : null,
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(color: Colors.white.withOpacity(0.07)),
          ),
        ),
        child: BottomNavigationBar(
          currentIndex: _tab,
          onTap: (i) => setState(() => _tab = i),
          items: [
            const BottomNavigationBarItem(
              icon: Icon(Icons.wifi_tethering_rounded),
              activeIcon: Icon(Icons.wifi_tethering_rounded),
              label: 'Devices',
            ),
            BottomNavigationBarItem(
              icon: Badge(
                isLabelVisible: pending > 0,
                label: Text('$pending'),
                backgroundColor: AppTheme.accent,
                textColor: const Color(0xFF001A0F),
                child: const Icon(Icons.swap_horiz_rounded),
              ),
              label: 'Transfers',
            ),
            BottomNavigationBarItem(
              icon: Badge(
                isLabelVisible: state.messages.any((m) => !m.isOutgoing),
                backgroundColor: AppTheme.accent,
                child: const Icon(Icons.chat_bubble_outline_rounded),
              ),
              label: 'Messages',
            ),
          ],
        ),
      ),
    );
  }
}

class _SendFAB extends StatelessWidget {
  final AppState state;
  const _SendFAB({required this.state});

  @override
  Widget build(BuildContext context) {
    final peers = state.discoveryService.peerList;

    return FloatingActionButton.extended(
      onPressed: peers.isEmpty
          ? null
          : () => _showPeerPicker(context, peers, state),
      backgroundColor: peers.isEmpty ? AppTheme.surfaceElevated : AppTheme.accent,
      foregroundColor: peers.isEmpty
          ? AppTheme.textSecondary
          : const Color(0xFF001A0F),
      icon: const Icon(Icons.upload_rounded),
      label: Text(
        peers.isEmpty ? 'No devices nearby' : 'Quick Send',
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
    );
  }

  void _showPeerPicker(BuildContext context, peers, AppState state) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.surfaceCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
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
            const SizedBox(height: 16),
            const Text(
              'Choose destination',
              style: TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            ...peers.map((d) => ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Text(d.platformIcon,
                      style: const TextStyle(fontSize: 24)),
                  title: Text(d.name,
                      style:
                          const TextStyle(color: AppTheme.textPrimary)),
                  subtitle: Text(d.ip,
                      style: const TextStyle(
                          color: AppTheme.textSecondary, fontSize: 12)),
                  trailing: const Icon(Icons.chevron_right_rounded,
                      color: AppTheme.textSecondary),
                  onTap: () async {
                    Navigator.pop(context);
                    final result = await FilePicker.platform
                        .pickFiles(allowMultiple: false);
                    if (result?.files.single.path != null) {
                      state.sendFile(d, result!.files.single.path!);
                    }
                  },
                )),
          ],
        ),
      ),
    );
  }
}
