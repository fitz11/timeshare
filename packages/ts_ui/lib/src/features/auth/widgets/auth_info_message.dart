// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:material_ui/material_ui.dart';

/// Info message widget displayed on the authentication screen.
///
/// Shows an info message with an optional resend verification email button.
class AuthInfoMessage extends StatelessWidget {
  final String message;
  final String? pendingVerificationEmail;
  final bool isResendingVerification;
  final VoidCallback? onResendVerification;

  const AuthInfoMessage({
    super.key,
    required this.message,
    this.pendingVerificationEmail,
    this.isResendingVerification = false,
    this.onResendVerification,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.info_outline,
                color: theme.colorScheme.onPrimaryContainer,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  message,
                  style: TextStyle(color: theme.colorScheme.onPrimaryContainer),
                ),
              ),
            ],
          ),
          if (pendingVerificationEmail != null) ...[
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: _ResendButton(
                isLoading: isResendingVerification,
                onPressed: onResendVerification,
                theme: theme,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ResendButton extends StatelessWidget {
  final bool isLoading;
  final VoidCallback? onPressed;
  final ThemeData theme;

  const _ResendButton({
    required this.isLoading,
    required this.onPressed,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    return TextButton.icon(
      onPressed: isLoading ? null : onPressed,
      icon: isLoading
          ? SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: theme.colorScheme.primary,
              ),
            )
          : const Icon(Icons.email_outlined, size: 18),
      label: const Text('Resend verification email'),
      style: TextButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        visualDensity: VisualDensity.compact,
      ),
    );
  }
}
