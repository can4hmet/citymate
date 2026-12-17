import 'package:citymate/core/routing/app_routes.dart';
import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:citymate/features/auth/application/auth_controller.dart';
import 'package:citymate/features/auth/domain/auth_failure.dart';
import 'package:citymate/features/auth/presentation/auth_failure_messages.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Deleting is irreversible, so the dialogue says what goes with it.
///
/// §4 asks for the explanation to be part of the act rather than a line in a
/// document somewhere: reviews, favourites, appointments and the consent
/// record all cascade from the account row, and someone pressing this is
/// entitled to know that before it happens rather than after.
class DeleteAccountButton extends ConsumerStatefulWidget {
  const DeleteAccountButton({required this.userId, super.key});
  final String userId;

  @override
  ConsumerState<DeleteAccountButton> createState() =>
      _DeleteAccountButtonState();
}

class _DeleteAccountButtonState extends ConsumerState<DeleteAccountButton> {
  bool _busy = false;

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: _busy ? null : _confirm,
    child: Text(
      'Hesabımı sil',
      style: AppTextStyles.bodySmall.copyWith(color: context.colors.error),
    ),
  );

  Future<void> _confirm() async {
    if (_busy) return;
    final repository = ref.read(authRepositoryProvider);
    final original = repository.currentState;
    if (original.user?.id != widget.userId || original.requiresPasswordReset) {
      return;
    }
    setState(() => _busy = true);
    try {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          scrollable: true,
          title: const Text('Hesabınız silinsin mi?'),
          content: const Text(
            'Hesabınızla birlikte adınız, yorumlarınız, puanlarınız, favori '
            'listeleriniz, randevularınız ve verdiğiniz onayların kaydı '
            'kalıcı olarak silinir.\n\n'
            'Bu işlem geri alınamaz. Aynı e-posta ile yeniden kayıt '
            'olabilirsiniz, ama eski verileriniz geri gelmez.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Vazgeç'),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Hesabımı sil'),
            ),
          ],
        ),
      );

      // This dialog can outlive a login or be covered by a recovery link.
      if (confirmed != true ||
          !mounted ||
          !identical(repository.currentState, original) ||
          ref.read(authControllerProvider).user?.id != original.user?.id) {
        return;
      }
      await repository.deleteAccount();
      if (mounted && !repository.currentState.isAuthenticated) {
        context.go(AppRoutes.home);
      }
    } on AuthFailure catch (failure) {
      if (!mounted || !identical(repository.currentState, original)) return;
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(authFailureMessage(failure))));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}
