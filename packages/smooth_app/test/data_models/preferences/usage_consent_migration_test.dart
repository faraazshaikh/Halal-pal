import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smooth_app/data_models/preferences/user_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('an install from before the opt-in starts again with usage off, '
      'and a later choice is kept', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'init': true,
      'prefs_version': 4,
      'user_tracking': true,
      'crash_reports': true,
    });
    final UserPreferences preferences =
        await UserPreferences.getUserPreferences();
    expect(preferences.userTracking, isTrue);

    await UserPreferencesMigrationTool.onUpgrade(preferences, 4, 5);
    expect(preferences.userTracking, isFalse);
    expect(preferences.onAnalyticsChanged.value, isFalse);
    expect(preferences.crashReports, isTrue);

    // Turned on by the user after the update: the next start leaves it on.
    await preferences.setUserTracking(true);
    await UserPreferencesMigrationTool.onUpgrade(preferences, 5, 5);
    expect(preferences.userTracking, isTrue);
  });
}
