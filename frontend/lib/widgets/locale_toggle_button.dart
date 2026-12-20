import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_colors.dart';
import '../l10n/app_strings.dart';
import '../providers/locale_provider.dart';

/// Compact VI / EN language toggle pill compatible with desktop and mobile
/// (`390x844`) layouts.
class LocaleToggleButton extends StatelessWidget {
  const LocaleToggleButton({super.key, this.compact = false});

  static const Key toggleKey = Key('locale-toggle-button');

  final bool compact;

  @override
  Widget build(BuildContext context) {
    LocaleProvider? localeProvider;
    try {
      localeProvider = Provider.of<LocaleProvider>(context);
    } on ProviderNotFoundException {
      return const SizedBox.shrink();
    }

    final isEnglish = localeProvider.isEnglish;
    final s = AppStrings.of(context);

    return Tooltip(
      message: s.switchLanguageTooltip,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: toggleKey,
          borderRadius: BorderRadius.circular(999),
          onTap: localeProvider.toggleLocale,
          child: Container(
            height: compact ? 30 : 36,
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 8 : 4,
              vertical: compact ? 0 : 3,
            ),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.surfaceMuted,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: AppColors.border),
            ),
            child: compact
                ? Text(
                    isEnglish ? 'EN' : 'VI',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
                      height: 1.1,
                    ),
                  )
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _LangSegment(label: 'VI', active: !isEnglish),
                      _LangSegment(label: 'EN', active: isEnglish),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

class _LangSegment extends StatelessWidget {
  const _LangSegment({required this.label, required this.active});

  final String label;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 28,
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 11),
      decoration: BoxDecoration(
        color: active ? AppColors.primary : Colors.transparent,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 13.5,
          fontWeight: FontWeight.w600,
          color: active ? Colors.white : AppColors.textSecondary,
          height: 1.1,
        ),
      ),
    );
  }
}
