import 'package:flutter/material.dart';

import '../core/localization/locale_controller.dart';

/// Reusable language selector menu for switching between English, Konkani,
/// Hindi, and Marathi without restarting the app.
class LanguageSelectorButton extends StatelessWidget {
  final LocaleController? controller;
  final Color iconColor;

  const LanguageSelectorButton({
    super.key,
    this.controller,
    this.iconColor = Colors.white,
  });

  @override
  Widget build(BuildContext context) {
    final localeController = controller ?? LocaleController();
    final l10n = context.l10n;

    return ListenableBuilder(
      listenable: localeController,
      builder: (context, _) {
        final currentCode = localeController.locale.languageCode;
        final currentName = LocaleController.nativeDisplayName(currentCode);

        return Semantics(
          button: true,
          label: '${l10n.language}: $currentName',
          child: PopupMenuButton<Locale>(
            tooltip: l10n.language,
            icon: Icon(Icons.translate, color: iconColor),
            initialValue: localeController.locale,
            onSelected: (selected) {
              localeController.setLocale(selected);
            },
            itemBuilder: (context) {
              return LocaleController.supportedLocales.map((supported) {
                final code = supported.languageCode;
                final isSelected = code == currentCode;
                final displayName = LocaleController.nativeDisplayName(code);
                return PopupMenuItem<Locale>(
                  value: supported,
                  child: Row(
                    children: [
                      SizedBox(
                        width: 24,
                        child: isSelected
                            ? const Icon(
                                Icons.check,
                                size: 18,
                                color: Color(0xFF0D9488),
                              )
                            : null,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          displayName,
                          style: TextStyle(
                            fontWeight: isSelected
                                ? FontWeight.bold
                                : FontWeight.normal,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList();
            },
          ),
        );
      },
    );
  }
}
