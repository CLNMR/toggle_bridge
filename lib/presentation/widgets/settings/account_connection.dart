import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../providers/settings_provider.dart';
import '../neumorphic/neu_button.dart';
import '../neumorphic/neu_card.dart';
import '../neumorphic/neu_text_field.dart';

class AccountConnection extends ConsumerStatefulWidget {
  const AccountConnection({super.key});

  @override
  ConsumerState<AccountConnection> createState() => _AccountConnectionState();
}

class _AccountConnectionState extends ConsumerState<AccountConnection> {
  final _tokenController = TextEditingController();
  final _tokenFocusNode = FocusNode();
  bool _isConnecting = false;
  bool _showToken = false;
  String? _error;

  @override
  void dispose() {
    _tokenController.dispose();
    _tokenFocusNode.dispose();
    super.dispose();
  }

  Future<void> _connect() async {
    final token = _tokenController.text.trim();
    print('[DEBUG AccountConnection] _connect() called');
    print('[DEBUG AccountConnection] Token length: ${token.length}');
    print('[DEBUG AccountConnection] Token (first 8 chars): ${token.length > 8 ? token.substring(0, 8) : token}...');

    if (token.isEmpty) {
      print('[DEBUG AccountConnection] Token is empty, showing error');
      setState(() => _error = 'Please enter your API token');
      return;
    }

    setState(() {
      _isConnecting = true;
      _error = null;
    });

    print('[DEBUG AccountConnection] Calling authStateProvider.login()...');
    final success = await ref.read(authStateProvider.notifier).login(token);
    print('[DEBUG AccountConnection] Login result: $success');

    setState(() {
      _isConnecting = false;
      if (!success) {
        print('[DEBUG AccountConnection] Login failed, showing error message');
        _error = 'Failed to connect. This could be due to an invalid API token or rate limiting (wait 1 hour and retry).';
      } else {
        print('[DEBUG AccountConnection] Login succeeded, clearing token field');
        _tokenController.clear();
      }
    });
  }

  Future<void> _disconnect() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.background,
        title: const Text('Disconnect Account'),
        content: const Text(
          'This will remove your API token and clear all local data. Are you sure?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text(
              'Disconnect',
              style: TextStyle(color: AppColors.error),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await ref.read(authStateProvider.notifier).logout();
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authStateProvider);
    final isConnected = authState.isAuthenticated;

    return NeuCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                isConnected ? Icons.cloud_done : Icons.cloud_off,
                color: isConnected ? AppColors.success : AppColors.textMuted,
              ),
              const SizedBox(width: 12),
              const Text(
                'Toggl Account',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: isConnected
                      ? AppColors.success.withValues(alpha: 0.15)
                      : AppColors.textMuted.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  isConnected ? 'Connected' : 'Not Connected',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: isConnected ? AppColors.success : AppColors.textMuted,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          if (isConnected) ...[
            // Connected state
            if (authState.email != null)
              _InfoRow(label: 'Email', value: authState.email!),
            if (authState.fullName != null)
              _InfoRow(label: 'Name', value: authState.fullName!),
            if (authState.selectedWorkspace != null)
              _InfoRow(label: 'Workspace', value: authState.selectedWorkspace!.name),

            const SizedBox(height: 16),

            NeuButton(
              onPressed: _disconnect,
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.logout, size: 18, color: AppColors.error),
                  SizedBox(width: 8),
                  Text(
                    'Disconnect',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.error,
                    ),
                  ),
                ],
              ),
            ),
          ] else ...[
            // Not connected state
            const Text(
              'Enter your Toggl API token to connect. You can find it in your Toggl Profile Settings.',
              style: TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),

            const SizedBox(height: 16),

            NeuTextField(
              controller: _tokenController,
              focusNode: _tokenFocusNode,
              hintText: 'Paste your API token here',
              obscureText: !_showToken,
              onTap: () => _tokenFocusNode.requestFocus(),
              suffixIcon: IconButton(
                icon: Icon(
                  _showToken ? Icons.visibility_off : Icons.visibility,
                  color: AppColors.textSecondary,
                ),
                onPressed: () => setState(() => _showToken = !_showToken),
              ),
            ),

            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(
                _error!,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.error,
                ),
              ),
            ],

            const SizedBox(height: 16),

            NeuButton(
              onPressed: _isConnecting ? null : _connect,
              color: AppColors.accent,
              isEnabled: !_isConnecting,
              child: _isConnecting
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.link, size: 18, color: Colors.white),
                        SizedBox(width: 8),
                        Text(
                          'Connect',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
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

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Text(
            '$label:',
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
