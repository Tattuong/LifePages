import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/services/trip_api.dart';
import '../providers/account_provider.dart';
import 'app_toast.dart';
import 'app_ui.dart';

Future<void> showAccountSheet(BuildContext context) {
  final account = context.read<AccountProvider>();
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: Theme.of(context).colorScheme.surface,
    builder: (_) => ChangeNotifierProvider.value(
        value: account, child: const _AccountSheet()),
  );
}

Future<void> saveLifeProgress(BuildContext context) async {
  final account = context.read<AccountProvider>();
  if (!account.signedIn) {
    showAccountSheet(context);
    AppToast.show(context,
        title: 'Sign in to save progress', icon: Icons.cloud_outlined);
    return;
  }
  if (account.saving) return;
  try {
    await account.saveProgress();
    if (context.mounted) AppToast.show(context, title: 'Progress saved');
  } on TripError catch (e) {
    if (context.mounted) {
      AppToast.show(context, title: e.message, icon: Icons.info_outline);
    }
  }
}

class AccountButton extends StatelessWidget {
  const AccountButton({super.key});
  @override
  Widget build(BuildContext context) {
    final account = context.watch<AccountProvider>();
    return TextButton.icon(
      onPressed: () => showAccountSheet(context),
      icon: Icon(
          account.signedIn
              ? Icons.account_circle
              : Icons.account_circle_outlined,
          size: 20),
      label: Text(account.signedIn ? account.nickname : 'Sign in',
          maxLines: 1, overflow: TextOverflow.ellipsis),
    );
  }
}

class _AccountSheet extends StatefulWidget {
  const _AccountSheet();
  @override
  State<_AccountSheet> createState() => _AccountSheetState();
}

class _AccountSheetState extends State<_AccountSheet> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _nickname = TextEditingController();
  bool _register = false;
  bool _working = false;
  bool _obscure = true;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _nickname.dispose();
    super.dispose();
  }

  void _error(String message) {
    AppToast.show(context, title: message, icon: Icons.info_outline);
  }

  Future<void> _submit() async {
    if (_working) return;
    final account = context.read<AccountProvider>();
    final logout = account.signedIn;
    final email = _email.text.trim();
    if (!logout) {
      if (!RegExp(r'^[^@\s]+@[^@\s]+$').hasMatch(email)) {
        return _error('Enter a valid email');
      }
      if (_password.text.length < 6) {
        return _error('Password must be at least 6 characters');
      }
      if (_register && _nickname.text.trim().isEmpty) {
        return _error('Enter a nickname');
      }
    }
    FocusScope.of(context).unfocus();
    setState(() => _working = true);
    try {
      if (logout) {
        await account.signOut();
      } else {
        await account.authenticate(
            email: email,
            password: _password.text,
            nickname: _register ? _nickname.text : null);
      }
      if (!mounted) return;
      AppToast.show(context,
          title: logout
              ? 'Signed out'
              : _register
                  ? 'Account created'
                  : 'Signed in');
      Navigator.pop(context);
    } on TripError catch (e) {
      if (mounted) _error(e.message);
    } catch (_) {
      if (mounted) _error('Could not update your account. Please try again.');
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final account = context.watch<AccountProvider>();
    final busy = _working || account.saving;
    final colors = Theme.of(context).colorScheme;
    const spacing = SizedBox(height: 12);
    return SafeArea(
      top: false,
      child: Padding(
        padding:
            EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(children: [
                  Icon(Icons.bookmark_outline_rounded,
                      color: colors.primary, size: 28),
                  const SizedBox(width: 8),
                  Text('Account',
                      style: AppTypography.title(size: 26, context: context)),
                ]),
                spacing,
                if (account.notice != null) ...[
                  Text(account.notice!, style: TextStyle(color: colors.error)),
                  spacing,
                ],
                if (account.signedIn) ...[
                  Text(account.nickname,
                      style: AppTypography.title(size: 21, context: context)),
                  Text(account.email,
                      style: AppTypography.body(context: context)),
                  spacing,
                  Text('Level ${account.level}  ·  Best ${account.bestScore}',
                      style:
                          AppTypography.labelBold(size: 16, context: context)),
                  Text(
                      'Each finished wish adds one level and one point. Your pages and photos stay on this device.',
                      style: AppTypography.body(context: context)),
                  if (account.pendingCount > 0) ...[
                    spacing,
                    Text('Purchases waiting to sync: ${account.pendingCount}'),
                    TextButton(
                        onPressed: busy ? null : account.sync,
                        child: const Text('Retry sync')),
                  ],
                  const SizedBox(height: 20),
                  FilledButton.icon(
                      onPressed: busy ? null : () => saveLifeProgress(context),
                      icon: const Icon(Icons.cloud_upload_outlined),
                      label:
                          Text(account.saving ? 'Saving…' : 'Save progress')),
                  OutlinedButton(
                      onPressed: busy ? null : _submit,
                      child: Text(_working ? 'Signing out…' : 'Sign out')),
                ] else ...[
                  Text(
                      'Use LifePages without an account. Sign in to save your progress and record pack purchases. Your wishes and photos stay on this device.',
                      style: AppTypography.body(context: context)),
                  spacing,
                  TextField(
                      controller: _email,
                      enabled: !busy,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      autocorrect: false,
                      autofillHints: const [AutofillHints.email],
                      decoration: const InputDecoration(
                          labelText: 'Email', border: OutlineInputBorder())),
                  spacing,
                  TextField(
                      controller: _password,
                      enabled: !busy,
                      obscureText: _obscure,
                      enableSuggestions: false,
                      autocorrect: false,
                      autofillHints: [
                        _register
                            ? AutofillHints.newPassword
                            : AutofillHints.password
                      ],
                      textInputAction: _register
                          ? TextInputAction.next
                          : TextInputAction.done,
                      onSubmitted: _register ? null : (_) => _submit(),
                      decoration: InputDecoration(
                          labelText: 'Password',
                          border: const OutlineInputBorder(),
                          suffixIcon: IconButton(
                              tooltip:
                                  _obscure ? 'Show password' : 'Hide password',
                              onPressed: () =>
                                  setState(() => _obscure = !_obscure),
                              icon: Icon(_obscure
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined)))),
                  if (_register) ...[
                    spacing,
                    TextField(
                        controller: _nickname,
                        enabled: !busy,
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) => _submit(),
                        decoration: const InputDecoration(
                            labelText: 'Nickname',
                            border: OutlineInputBorder())),
                  ],
                  const SizedBox(height: 20),
                  FilledButton(
                      onPressed: busy ? null : _submit,
                      child: Text(_working
                          ? 'Please wait…'
                          : _register
                              ? 'Create account'
                              : 'Sign in')),
                  OutlinedButton(
                      onPressed: busy
                          ? null
                          : () => setState(() => _register = !_register),
                      child: Text(_register ? 'Sign in' : 'Create account')),
                ],
                TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Close')),
              ]),
        ),
      ),
    );
  }
}
