import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../theme/app_colors.dart';
import 'locale_provider.dart';

class LanguageSelector extends ConsumerWidget {
  final bool isCompact;

  const LanguageSelector({super.key, this.isCompact = false});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentLocale = ref.watch(localeProvider);

    return PopupMenuButton<Locale>(
      icon: isCompact
          ? const Icon(Icons.language_rounded, color: AppColors.saffronPrimary)
          : Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                border: Border.all(color: AppColors.stoneBorder),
                borderRadius: BorderRadius.circular(20),
                color: Colors.white,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.translate_rounded,
                    size: 16,
                    color: AppColors.saffronPrimary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    SupportedLocales.getDisplayName(currentLocale),
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.darkSlate,
                    ),
                  ),
                  const Icon(
                    Icons.arrow_drop_down_rounded,
                    size: 18,
                    color: AppColors.subtleGrey,
                  ),
                ],
              ),
            ),
      onSelected: (Locale locale) {
        ref.read(localeProvider.notifier).setLocale(locale);
      },
      itemBuilder: (BuildContext context) => [
        const PopupMenuItem(
          value: SupportedLocales.english,
          child: Text('English'),
        ),
        const PopupMenuItem(
          value: SupportedLocales.hindi,
          child: Text('हिन्दी (Hindi)'),
        ),
        const PopupMenuItem(
          value: SupportedLocales.gujarati,
          child: Text('ગુજરાતી (Gujarati)'),
        ),
      ],
    );
  }
}
