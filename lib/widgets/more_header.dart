import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/constants/app_strings.dart';
import '../providers/account_provider.dart';
import 'account_sheet.dart';
import 'app_ui.dart';
import 'life_nav.dart';

class MoreHeader extends StatelessWidget {
  const MoreHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final account = context.watch<AccountProvider>();
    final colors = Theme.of(context).colorScheme;
    final signedIn = account.signedIn;
    final name = signedIn ? account.nickname.trim() : 'Sign in';
    final initial = name.characters.firstOrNull;
    final showInitial =
        signedIn && initial != null && !RegExp(r'^\d').hasMatch(initial);
    return Row(
      children: [
        Text(AppStrings.t(context, 'tabMore'),
            style: AppTypography.display(size: 32, context: context)),
        const SizedBox(width: 4),
        if (MediaQuery.sizeOf(context).width >= 350 &&
            MediaQuery.textScalerOf(context).scale(16) < 21)
          const SizedBox(width: 44, height: 34, child: WishSprig()),
        const SizedBox(width: 12),
        Expanded(
          child: Align(
            alignment: Alignment.centerRight,
            child: Material(
              color: colors.surface,
              shape: StadiumBorder(
                  side:
                      BorderSide(color: colors.primary.withValues(alpha: .16))),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => showAccountSheet(context),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(7, 7, 12, 7),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ExcludeSemantics(
                        child: CircleAvatar(
                          radius: 17,
                          backgroundColor: colors.primary,
                          foregroundColor: colors.onPrimary,
                          child: showInitial
                              ? Text(initial.toUpperCase(),
                                  style: AppTypography.title(
                                      size: 16, color: colors.onPrimary))
                              : const Icon(Icons.person_rounded, size: 21),
                        ),
                      ),
                      const SizedBox(width: 9),
                      Flexible(
                        child: Text(name.isEmpty ? 'Account' : name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.title(
                                size: 16, context: context)),
                      ),
                      const SizedBox(width: 6),
                      Icon(Icons.expand_more_rounded,
                          size: 19, color: colors.onSurfaceVariant),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
