import 'package:flutter/material.dart';
import 'package:openfoodfacts/openfoodfacts.dart';
import 'package:provider/provider.dart';
import 'package:smooth_app/data_models/preferences/user_preferences.dart';
import 'package:smooth_app/generic_lib/design_constants.dart';
import 'package:smooth_app/helpers/halal_checker.dart';
import 'package:smooth_app/helpers/halal_product.dart';
import 'package:smooth_app/helpers/halal_reporting.dart';
import 'package:smooth_app/helpers/report_issue.dart';

/// Colours, icon and wording for each halal verdict.
class HalalStyle {
  const HalalStyle({
    required this.label,
    required this.subtitle,
    required this.color,
    required this.colorOnDark,
    required this.icon,
  });

  final String label;
  final String subtitle;

  /// Background of the banner (under white text), and text on a light page.
  /// Each one keeps a contrast of at least 4.5 to 1 in both places.
  final Color color;

  /// The same colour for text and dots on a dark background.
  final Color colorOnDark;
  final IconData icon;

  /// The verdict's colour for text on the current page background.
  Color textColor(Brightness brightness) =>
      brightness == Brightness.light ? color : colorOnDark;

  static HalalStyle of(HalalResult result) =>
      result.verdict == HalalVerdict.clear && result.certified
      ? _certified
      : ofVerdict(result.verdict);

  /// "Halal" is kept for products that carry a halal label. Anything else can
  /// at best have nothing against it in the ingredient list.
  static const HalalStyle _certified = HalalStyle(
    label: 'Halal',
    subtitle: 'Has a halal label, and nothing haram was found',
    color: Color(0xFF2E7D32),
    colorOnDark: Color(0xFF81C784),
    icon: Icons.verified_rounded,
  );

  static HalalStyle ofVerdict(HalalVerdict verdict) => switch (verdict) {
    HalalVerdict.haram => const HalalStyle(
      label: 'Haram',
      subtitle: 'Contains haram ingredients',
      color: Color(0xFFC62828),
      colorOnDark: Color(0xFFFF8A80),
      icon: Icons.close_rounded,
    ),
    HalalVerdict.mushbooh => const HalalStyle(
      label: 'Mushbooh',
      subtitle: 'Doubtful: depends on the source',
      color: Color(0xFFB35200),
      colorOnDark: Color(0xFFFFB74D),
      icon: Icons.warning_amber_rounded,
    ),
    HalalVerdict.clear => const HalalStyle(
      label: 'No haram found',
      subtitle: 'Nothing haram or doubtful in the ingredient list',
      color: Color(0xFF2E7D32),
      colorOnDark: Color(0xFF81C784),
      icon: Icons.check_rounded,
    ),
    HalalVerdict.unreadable => const HalalStyle(
      label: "Can't read this list",
      subtitle: 'Check the pack yourself: the app does not know this text',
      color: Color(0xFF616161),
      colorOnDark: Color(0xFFBDBDBD),
      icon: Icons.translate_rounded,
    ),
    HalalVerdict.unknown => const HalalStyle(
      label: 'No data',
      subtitle: 'No ingredient list: check the pack yourself',
      color: Color(0xFF616161),
      colorOnDark: Color(0xFFBDBDBD),
      icon: Icons.help_outline_rounded,
    ),
  };
}

/// Verdict banner on the product page: a big coloured status, then the
/// ingredients that caused it.
///
/// Texts are hardcoded in English on purpose (personal fork).
class HalalCard extends StatelessWidget {
  const HalalCard(
    this.product, {
    this.showDisclaimer = true,
    this.maxFindings,
    super.key,
  });

  final Product product;
  final bool showDisclaimer;

  /// Where space is short: how many findings to list, worst first. The rest
  /// are counted in a line that points to the product page.
  final int? maxFindings;

  @override
  Widget build(BuildContext context) {
    final bool relaxed = context.watch<UserPreferences>().halalRelaxed;
    final HalalResult result = checkHalalProduct(product, relaxed: relaxed);
    HalalReporting.trackVerdict(product.barcode, result.verdict.name);
    final HalalStyle style = HalalStyle.of(result);
    final TextTheme textTheme = Theme.of(context).textTheme;
    final List<HalalFinding> shown = maxFindings == null
        ? result.findings
        : result.findings.take(maxFindings!).toList(growable: false);
    final int hidden = result.findings.length - shown.length;

    return Container(
      width: double.infinity,
      color: style.color,
      padding: const EdgeInsets.all(MEDIUM_SPACE),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          MergeSemantics(
            child: Row(
              children: <Widget>[
                Container(
                  width: 64,
                  height: 64,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(style.icon, color: style.color, size: 40),
                ),
                const SizedBox(width: MEDIUM_SPACE),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        style.label,
                        style: textTheme.headlineMedium?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        style.subtitle,
                        style: textTheme.bodyMedium?.copyWith(
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (result.findings.isNotEmpty) ...<Widget>[
            const SizedBox(height: MEDIUM_SPACE),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(SMALL_SPACE),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.25),
                borderRadius: ROUNDED_BORDER_RADIUS,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  for (final HalalFinding finding in shown)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Padding(
                            padding: const EdgeInsets.only(top: 5, right: 8),
                            child: Icon(
                              finding.counted
                                  ? Icons.circle
                                  : Icons.circle_outlined,
                              size: 10,
                              color: finding.counted
                                  ? HalalStyle.ofVerdict(
                                      finding.verdict,
                                    ).colorOnDark
                                  : Colors.white70,
                            ),
                          ),
                          Expanded(
                            child: Text(
                              finding.counted
                                  ? '${finding.term}: ${finding.reason}'
                                  : '${finding.term}: ${finding.reason} '
                                        '(not counted in Relaxed mode)',
                              style: textTheme.bodyMedium?.copyWith(
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (hidden > 0)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Text(
                        '+ $hidden more. Tap to see all.',
                        style: textTheme.bodyMedium?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
          if (!result.fullyRead &&
              result.verdict == HalalVerdict.mushbooh) ...<Widget>[
            const SizedBox(height: SMALL_SPACE),
            Text(
              'The app could not read the whole list, so there may be more. '
              'Check the pack.',
              style: textTheme.bodyMedium?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
          if (showDisclaimer) ...<Widget>[
            const SizedBox(height: SMALL_SPACE),
            Text(
              'Based on the ingredient list only. Not a halal certificate: '
              'check the pack for a halal mark.',
              style: textTheme.bodySmall?.copyWith(color: Colors.white),
            ),
            const SizedBox(height: SMALL_SPACE),
            OutlinedButton.icon(
              onPressed: () => reportProductIssue(
                context,
                product: product,
                result: result,
                verdictLabel: style.label,
                relaxed: relaxed,
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white,
                side: const BorderSide(color: Colors.white70),
              ),
              icon: const Icon(Icons.flag_outlined, size: 18),
              label: const Text('Wrong verdict? Report this product'),
            ),
          ],
        ],
      ),
    );
  }
}

/// The scan card, where the height is fixed: the verdict first, then [child]
/// in what is left. A verdict too tall for the card (large text, small phone)
/// scrolls instead of being cut off.
class HalalScanCardBody extends StatelessWidget {
  const HalalScanCardBody({
    required this.product,
    required this.child,
    super.key,
  });

  final Product product;
  final Widget child;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (BuildContext context, BoxConstraints constraints) => Column(
      children: <Widget>[
        ConstrainedBox(
          constraints: BoxConstraints(maxHeight: constraints.maxHeight * 0.75),
          child: SingleChildScrollView(
            child: HalalCard(product, showDisclaimer: false, maxFindings: 3),
          ),
        ),
        Expanded(child: child),
      ],
    ),
  );
}
