import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:smooth_app/data_models/preferences/user_preferences.dart';
import 'package:smooth_app/data_models/user_management_provider.dart';
import 'package:smooth_app/helpers/report_issue.dart';
import 'package:smooth_app/l10n/app_localizations.dart';
import 'package:smooth_app/pages/preferences_v2/cards/preference_card.dart';
import 'package:smooth_app/pages/preferences_v2/roots/app_settings_root.dart';
import 'package:smooth_app/pages/preferences_v2/roots/default_root.dart';
import 'package:smooth_app/pages/preferences_v2/roots/dev_mode_root.dart';
import 'package:smooth_app/pages/preferences_v2/roots/legal_information_root.dart';
import 'package:smooth_app/pages/preferences_v2/roots/preferences_root.dart';
import 'package:smooth_app/pages/preferences_v2/tiles/external_search_tiles/external_search_preference_tile.dart';
import 'package:smooth_app/pages/preferences_v2/tiles/navigation_preference_tile.dart';
import 'package:smooth_app/pages/preferences_v2/tiles/preference_tile.dart';
import 'package:smooth_app/resources/app_icons.dart' as icons;
import 'package:smooth_app/themes/smooth_theme_colors.dart';

class PreferencesPage extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final AppLocalizations appLocalizations = AppLocalizations.of(context);
    final UserPreferences userPreferences = context.watch<UserPreferences>();
    context.watch<UserManagementProvider>();

    return ChangeNotifierProvider<PreferencesRootSearchController>(
      create: (_) => PreferencesRootSearchController(),
      child: DefaultPreferencesRoot(
        title: 'Halal Pal',
        cards: <PreferenceCard>[
          PreferenceCard(
            title: appLocalizations.preferences_page_customize_app_title,
            tiles: <PreferenceTile>[_buildAppSettingsTile(appLocalizations)],
          ),
          PreferenceCard(
            title: appLocalizations.preferences_card_about,
            tiles: <PreferenceTile>[
              _buildVersionTile(),
              _buildLegalInformationTile(appLocalizations),
              if (userPreferences.devMode > 0)
                _buildDevModeTile(
                  appLocalizations,
                  context.extension<SmoothColorsThemeExtension>().error,
                ),
            ],
          ),
        ],
        searchRoots: const <PreferencesRoot>[],
        externalSearchTiles: const <ExternalSearchPreferenceTile>[],
      ),
    );
  }

  // Customize App section
  NavigationPreferenceTile _buildAppSettingsTile(
    AppLocalizations appLocalizations,
  ) {
    return NavigationPreferenceTile(
      leading: const icons.Personalization.alt(size: 20.0),
      title: appLocalizations.myPreferences_settings_title,
      subtitleText: appLocalizations.myPreferences_settings_subtitle,
      root: AppSettingsRoot(
        title: appLocalizations.myPreferences_settings_title,
      ),
    );
  }

  // About section
  PreferenceTile _buildVersionTile() {
    return PreferenceTile(
      leading: const icons.Info(),
      title: 'Version',
      subtitle: FutureBuilder<String>(
        future: halalPalVersionLabel(),
        builder: (BuildContext context, AsyncSnapshot<String> snapshot) =>
            Text(snapshot.data ?? ''),
      ),
    );
  }

  NavigationPreferenceTile _buildLegalInformationTile(
    AppLocalizations appLocalizations,
  ) {
    return NavigationPreferenceTile(
      leading: const icons.Law(),
      title: appLocalizations.preferences_legal_information_title,
      subtitleText: appLocalizations.preferences_legal_information_subtitle,
      root: LegalInformationRoot(
        title: appLocalizations.preferences_legal_information_title,
      ),
    );
  }

  NavigationPreferenceTile _buildDevModeTile(
    AppLocalizations appLocalizations,
    Color iconColor,
  ) {
    return NavigationPreferenceTile(
      icon: const icons.DangerousZone(),
      title: appLocalizations.preferences_page_open_food_facts_labs_title,
      subtitleText: appLocalizations.dev_preferences_screen_subtitle,
      root: DevModeRoot(
        title: appLocalizations.preferences_page_open_food_facts_labs_title,
      ),
    );
  }
}
