import 'package:smooth_app/helpers/halal_rules.dart';
import 'package:smooth_app/helpers/halal_vocabulary.dart';

/// Result of a halal check, from worst to best.
enum HalalVerdict {
  /// At least one ingredient is haram.
  haram,

  /// No haram ingredient, but at least one depends on its source.
  mushbooh,

  /// The app could read the ingredients and nothing was flagged.
  /// This is NOT a halal certification.
  clear,

  /// There is an ingredient list, but the app could not read it: another
  /// language, or text such as "see pack". Never shown as fine.
  unreadable,

  /// There is no ingredient information to check.
  unknown,
}

class HalalFinding {
  const HalalFinding({
    required this.term,
    required this.reason,
    required this.verdict,
    this.counted = true,
  });

  final String term;
  final String reason;
  final HalalVerdict verdict;

  /// False when the "Relaxed" setting leaves this doubtful item out of the
  /// verdict. It is still shown, marked as not counted.
  final bool counted;
}

class HalalResult {
  const HalalResult({
    required this.verdict,
    required this.findings,
    this.certified = false,
    this.fullyRead = true,
  });

  final HalalVerdict verdict;
  final List<HalalFinding> findings;

  /// True if the product carries a halal label.
  final bool certified;

  /// False if part of the list could not be read, so more may be hidden.
  final bool fullyRead;
}

/// One ingredient as Open Food Facts understood it: a language-neutral id such
/// as "en:pork-fat", and whether that id is in its official list.
class HalalIngredient {
  const HalalIngredient(this.id, {required this.known});

  final String id;
  final bool known;
}

/// Deterministic halal check: the same input always gives the same verdict,
/// and a haram match can never be overridden.
///
/// A product is only [HalalVerdict.clear] if the app could really read its
/// ingredients: an English text made of words it knows, or a list where Open
/// Food Facts recognised every ingredient ([ingredients]).
///
/// [ingredientsText] and [otherTexts] are the same list in any language.
/// [halalCertified] is true when the product's labels say it is halal: then
/// only the things that are never allowed are flagged.
/// [relaxed] stops the low-concern doubtful items from counting.
HalalResult checkHalal({
  String? ingredientsText,
  Iterable<String> otherTexts = const <String>[],
  List<String>? additiveNames,
  List<HalalIngredient> ingredients = const <HalalIngredient>[],
  bool halalCertified = false,
  bool relaxed = false,
}) {
  final Set<String> texts = <String>{
    for (final String? text in <String?>[ingredientsText, ...otherTexts])
      if (text != null) _normalise(text),
  }..removeWhere((String text) => !_saysSomething(text));
  final List<String> additives = <String>[
    for (final String name in additiveNames ?? const <String>[])
      _normalise(name),
  ];

  final _Findings found = _Findings();
  final List<String> readable = <String>[
    for (final String text in texts)
      if (isReadableEnglish(text)) text,
  ];

  for (final String text in texts) {
    final bool isReadable = readable.contains(text);
    _checkText(
      text,
      found,
      halalCertified: halalCertified,
      skip: isReadable ? const <String>{} : _AMBIGUOUS_ABROAD,
    );
    _checkForeignText(text, found, halalCertified: halalCertified);
  }

  // The same rules on the names Open Food Facts gave each ingredient. If an
  // English text already mentions the word, that text decides: it knows the
  // context ("microbial rennet", "alcohol-free").
  final String names = _normalise(
    ingredients
        .where((HalalIngredient i) => i.known && i.id.startsWith('en:'))
        .map((HalalIngredient i) => i.id.substring(3).replaceAll('-', ' '))
        .join(', '),
  );
  if (names.isNotEmpty) {
    _checkText(
      names,
      found,
      halalCertified: halalCertified,
      unlessMentionedIn: readable,
    );
  }

  // Open Food Facts works these out from the list, so anything the list itself
  // already settled ("soya lecithin" for E322) is not asked again.
  for (final String additive in additives) {
    _checkENumbers(
      _extractENumbers(additive),
      found,
      halalCertified: halalCertified,
      unlessMentionedIn: <String>[...readable, names],
      wordsIn: texts,
    );
  }

  final bool allKnown =
      ingredients.isNotEmpty &&
      ingredients.every(
        (HalalIngredient i) => i.known && i.id.startsWith('en:'),
      );
  final bool hasList = texts.isNotEmpty || ingredients.isNotEmpty;
  return found.finish(
    relaxed: relaxed,
    certified: halalCertified,
    hasList: hasList,
    isRead: readable.isNotEmpty || allKnown,
  );
}

/// True if the product's labels say it is halal certified.
///
/// Open Food Facts gives every halal certificate the tag "en:halal" as well,
/// so only that exact tag counts. Any label that denies it ("non-halal",
/// "pas-halal") wins.
bool isHalalCertifiedByLabels(List<String>? labelsTags) {
  if (labelsTags == null) {
    return false;
  }
  bool certified = false;
  for (final String tag in labelsTags) {
    final String t = tag.toLowerCase();
    if (!t.contains('halal')) {
      continue;
    }
    if (_NEGATIVE_LABEL.hasMatch(t)) {
      return false;
    }
    if (_HALAL_LABEL.hasMatch(t)) {
      certified = true;
    }
  }
  return certified;
}

final RegExp _HALAL_LABEL = RegExp(r'^[a-z]{2}:(?:certified-)?halal$');
final RegExp _NEGATIVE_LABEL = RegExp(
  r'(?:^|[:-])(?:non?|not|un\w*|without|pas|sans|nicht|kein\w*|ohne|sin|senza|'
  r'niet|geen|nie|bez|inte|ikke|sem|degil|haram)(?:-|$)',
);

/// True if [text] is an ingredient list in English that the app understands:
/// most of its words are known English ingredient words.
bool isReadableEnglish(String text) {
  int known = 0;
  int unknown = 0;
  bool anyWord = false;
  for (final RegExpMatch match in _WORD.allMatches(text.toLowerCase())) {
    final String word = match.group(0)!;
    anyWord = anyWord || word.length > 2;
    if (HALAL_FOREIGN_WORDS.contains(word)) {
      unknown += 2;
    } else if (word.length < 3 || HALAL_NEUTRAL_WORDS.contains(word)) {
      continue;
    } else if (_isKnownWord(word)) {
      known++;
    } else {
      unknown++;
    }
  }
  if (!anyWord) {
    // Nothing but E-numbers: the same in every language.
    return _extractENumbers(text.toLowerCase()).isNotEmpty;
  }
  return known > 0 && known >= _READABLE_SHARE * (known + unknown);
}

/// Share of the words that must be known English ingredient words.
const double _READABLE_SHARE = 0.65;

/// The ingredient list words, and every word the English rules look for.
final Set<String> _knownWords = <String>{
  ...HALAL_INGREDIENT_WORDS,
  for (final HalalRule rule in <HalalRule>[
    ...HALAL_HARAM_RULES,
    ...HALAL_MUSHBOOH_RULES,
  ])
    for (final String name in <String>[rule.term, ...rule.also])
      for (final RegExpMatch m in _WORD.allMatches(name))
        if (!HALAL_FOREIGN_WORDS.contains(m[0])) m[0]!,
};

bool _isKnownWord(String word) =>
    _knownWords.contains(word) ||
    (word.length > 3 &&
        word.endsWith('s') &&
        _knownWords.contains(word.substring(0, word.length - 1)));

final RegExp _WORD = RegExp(r'(?<![\p{L}\d])\p{L}+', unicode: true);
final RegExp _LETTERS = RegExp(r'\p{L}{2,}', unicode: true);

/// False for "-", "." or "12345", which some products have as their list.
bool _saysSomething(String text) =>
    _LETTERS.hasMatch(text) || _extractENumbers(text).isNotEmpty;

/// Short English words that mean something harmless in another language
/// (Turkish "ham" is "raw"). Not matched in text that is not English: the
/// foreign rules and the Open Food Facts ingredient names cover those lists.
const Set<String> _AMBIGUOUS_ABROAD = <String>{
  'ham',
  'port',
  'ale',
  'gin',
  'sake',
  'mead',
  'hog',
  'suar',
  'pig',
  'fortified or sparkling wine',
  'other spirit',
  'pork cut',
  'offal',
  'bone',
  'other meat',
  'cured pork',
  'spirits',
};

/// Lower case, plain quotes and hyphens, no allergen marks ("_milk_"), and one
/// spelling for the many ways to write mono- and diglycerides.
String _normalise(String text) => text
    .toLowerCase()
    .replaceAll(RegExp('[\u2018\u2019\u02bc`]'), "'")
    .replaceAll(RegExp('[\u2010-\u2015\u2212]'), '-')
    .replaceAll(RegExp(r'<[^>]*>'), '')
    .replaceAll(RegExp(r'[_*]'), '')
    .replaceAll(RegExp(r'\s+'), ' ')
    .replaceAllMapped(
      RegExp(r'\b(mono|di)[\s-]*(?:acyl)?glyceride'),
      (Match m) => '${m[1]}glyceride',
    )
    .replaceAll(
      RegExp(r'\bmono\s?-?\s?(?:and|&|/|,)\s?-?\s?diglyceride'),
      'monodiglyceride',
    )
    .trim();

/// A rule with its regular expressions, built once.
class _CompiledRule {
  _CompiledRule(this.rule)
    : pattern = RegExp(
        r'(?<!\p{L})(?:'
        '${<String>[rule.term, ...rule.also].map(RegExp.escape).join('|')}'
        r')(?:e?s)?(?!\p{L})',
        unicode: true,
      ),
      clearedBy = rule.clearedBy.isEmpty
          ? null
          : RegExp(
              '(?<!\\p{L})(?:${rule.clearedBy.map(RegExp.escape).join('|')})',
              unicode: true,
            ),
      notBefore = rule.notBefore == null
          ? null
          : RegExp('(?<!\\p{L})${rule.notBefore!}', unicode: true),
      notAfter = rule.notAfter == null
          ? null
          : RegExp(rule.notAfter!, unicode: true);

  final HalalRule rule;
  final RegExp pattern;
  final RegExp? clearedBy;
  final RegExp? notBefore;
  final RegExp? notAfter;
}

final List<_CompiledRule> _haram = HALAL_HARAM_RULES
    .map(_CompiledRule.new)
    .toList(growable: false);
final List<_CompiledRule> _mushbooh = HALAL_MUSHBOOH_RULES
    .map(_CompiledRule.new)
    .toList(growable: false);
final _CompiledRule _gelatin = _CompiledRule(
  const HalalRule('gelatin', '', also: <String>['gelatine']),
);
final Map<String, _CompiledRule> _byTerm = <String, _CompiledRule>{
  for (final _CompiledRule r in <_CompiledRule>[..._haram, ..._mushbooh])
    r.rule.term: r,
};
final List<(HalalForeignRule, RegExp)> _foreign = <(HalalForeignRule, RegExp)>[
  for (final HalalForeignRule rule in HALAL_FOREIGN_HARAM)
    (rule, RegExp(rule.pattern, unicode: true)),
];
final RegExp _foreignGelatin = RegExp(HALAL_FOREIGN_GELATIN, unicode: true);
final RegExp _foreignGelatinSource = RegExp(
  HALAL_FOREIGN_GELATIN_SOURCE,
  unicode: true,
);

/// The ingredients found so far.
class _Findings {
  final Map<String, HalalFinding> _found = <String, HalalFinding>{};
  final Set<String> _relaxed = <String>{};

  void add(String term, String reason, HalalVerdict verdict) {
    final String key = term.toLowerCase();
    // Never downgrade a haram finding.
    if (_found[key]?.verdict == HalalVerdict.haram) {
      return;
    }
    _found[key] = HalalFinding(term: term, reason: reason, verdict: verdict);
  }

  void addMushbooh(HalalRule rule) {
    add(rule.term, rule.reason, HalalVerdict.mushbooh);
    if (rule.relaxed) {
      _relaxed.add(rule.term.toLowerCase());
    }
  }

  HalalResult finish({
    required bool relaxed,
    required bool certified,
    required bool hasList,
    required bool isRead,
  }) {
    final List<HalalFinding> findings = <HalalFinding>[
      for (final MapEntry<String, HalalFinding> e in _found.entries)
        if (relaxed &&
            e.value.verdict == HalalVerdict.mushbooh &&
            _relaxed.contains(e.key))
          HalalFinding(
            term: e.value.term,
            reason: e.value.reason,
            verdict: e.value.verdict,
            counted: false,
          )
        else
          e.value,
    ];
    // Haram first, then mushbooh; items not counted go last.
    findings.sort((HalalFinding a, HalalFinding b) {
      if (a.counted != b.counted) {
        return a.counted ? -1 : 1;
      }
      return a.verdict.index.compareTo(b.verdict.index);
    });

    final Iterable<HalalFinding> counted = findings.where(
      (HalalFinding f) => f.counted,
    );
    final HalalVerdict verdict;
    if (counted.any((HalalFinding f) => f.verdict == HalalVerdict.haram)) {
      verdict = HalalVerdict.haram;
    } else if (counted.isNotEmpty) {
      verdict = HalalVerdict.mushbooh;
    } else if (!hasList) {
      verdict = HalalVerdict.unknown;
    } else if (certified || isRead) {
      verdict = HalalVerdict.clear;
    } else {
      verdict = HalalVerdict.unreadable;
    }
    return HalalResult(
      verdict: verdict,
      findings: findings,
      certified: certified,
      fullyRead: isRead || !hasList,
    );
  }
}

void _checkText(
  String text,
  _Findings found, {
  required bool halalCertified,
  Set<String> skip = const <String>{},
  List<String> unlessMentionedIn = const <String>[],
}) {
  bool applies(_CompiledRule r) =>
      !skip.contains(r.rule.term) &&
      !unlessMentionedIn.any(r.pattern.hasMatch) &&
      r.pattern.allMatches(text).any((Match m) => !_isHarmless(text, m, r));

  for (final _CompiledRule r in _haram) {
    if (applies(r)) {
      found.add(r.rule.term, r.rule.reason, HalalVerdict.haram);
    }
  }
  if (_NOT_HALAL.hasMatch(text)) {
    found.add('not halal', 'The pack says it is not halal', HalalVerdict.haram);
  }

  if (!halalCertified) {
    _checkGelatin(text, found, unlessMentionedIn: unlessMentionedIn);
    final bool rennetStated =
        _RENNET_STATED.hasMatch(text) ||
        unlessMentionedIn.any(_RENNET_STATED.hasMatch);
    for (final _CompiledRule r in _mushbooh) {
      if (rennetStated && r.rule.term == HALAL_CHEESE_TERM) {
        continue;
      }
      if (applies(r)) {
        found.addMushbooh(r.rule);
      }
    }
  }

  _checkENumbers(
    _extractENumbers(text),
    found,
    halalCertified: halalCertified,
    unlessMentionedIn: unlessMentionedIn,
    wordsIn: <String>[text],
  );
}

final RegExp _NOT_HALAL = RegExp(
  r"\bnon[\s-]halal\b(?! certif)|\bnot halal\b(?! certif)|"
  r'\bnot suitable for (?:a )?halal|\bunsuitable for (?:a )?halal|'
  r'\bhalal\s?:\s?no\b',
);
final RegExp _RENNET_STATED = RegExp(
  r'\b(?:microbial|vegetarian|vegetable|non[\s-]animal|plant|fermented)'
  r'[\s-](?:rennet|coagulant|enzyme)|'
  r'\brennet\s?[(\[]\s?(?:microbial|vegetarian|vegetable|non[\s-]animal)',
);

/// Gelatin is haram, unless the same ingredient says what it is made from.
void _checkGelatin(
  String text,
  _Findings found, {
  required List<String> unlessMentionedIn,
}) {
  if (unlessMentionedIn.any(_gelatin.pattern.hasMatch)) {
    return;
  }
  bool any = false;
  bool sourceStated = true;
  for (final RegExpMatch match in _gelatin.pattern.allMatches(text)) {
    if (_isNegated(text, match) || _isVegan(text, match)) {
      continue;
    }
    any = true;
    final String own = _ownIngredient(text, match);
    if (!_GELATIN_SOURCE.hasMatch(own) && !_saysHalal(own)) {
      sourceStated = false;
    }
  }
  if (any) {
    _addGelatin(found, sourceStated: sourceStated);
  }
}

void _addGelatin(_Findings found, {required bool sourceStated}) => found.add(
  'gelatin',
  sourceStated
      ? 'Source is stated, but check it is halal certified'
      : 'Gelatin with no stated source (often pork)',
  sourceStated ? HalalVerdict.mushbooh : HalalVerdict.haram,
);

final RegExp _GELATIN_SOURCE = RegExp(
  '(?<!\\p{L})(?:${HALAL_GELATIN_SOURCE_WORDS.join('|')})',
  unicode: true,
);

void _checkENumbers(
  Set<String> codes,
  _Findings found, {
  required bool halalCertified,
  List<String> unlessMentionedIn = const <String>[],
  Iterable<String> wordsIn = const <String>[],
}) {
  bool mentioned(String code) {
    if (unlessMentionedIn.any(
      (String text) => _extractENumbers(text).contains(code),
    )) {
      return true;
    }
    if (code == 'E322' && wordsIn.any(_PLANT_LECITHIN.hasMatch)) {
      return true;
    }
    // "E322 (soya lecithin)": the word rule has already judged it.
    final _CompiledRule? word = _byTerm[HALAL_E_NUMBER_WORDS[code]];
    return word != null &&
        <String>[...unlessMentionedIn, ...wordsIn].any(word.pattern.hasMatch);
  }

  for (final HalalRule rule in HALAL_HARAM_E_NUMBERS) {
    if (codes.contains(rule.term) && !mentioned(rule.term)) {
      found.add(rule.term, rule.reason, HalalVerdict.haram);
    }
  }
  if (halalCertified) {
    return;
  }
  if (codes.any(HALAL_GELATIN_E_NUMBERS.contains) &&
      !unlessMentionedIn.any(_gelatin.pattern.hasMatch)) {
    _addGelatin(found, sourceStated: false);
  }
  for (final HalalRule rule in HALAL_MUSHBOOH_E_NUMBERS) {
    if (codes.contains(rule.term) && !mentioned(rule.term)) {
      found.addMushbooh(rule);
    }
  }
}

/// Lecithin from a plant, in the languages of most labels: "lécithines
/// [soja]", "Sojalecithin", "соев лецитин".
final RegExp _PLANT_LECITHIN = RegExp(
  '(?:$_LECITHIN_PLANTS)[\\p{L}\\s-]{0,12}$_LECITHIN|'
  '$_LECITHIN\\p{L}*[\\s(\\[:]*(?:\\p{L}{1,4}\\s)?(?:$_LECITHIN_PLANTS)',
  unicode: true,
);
const String _LECITHIN = '(?:l[eé][ck]i[tz]h?in|лецитин)';
const String _LECITHIN_PLANTS =
    'soj|soy|soi|соев|соя|tournesol|sonnenblum|zonnebloem|girasol|'
    'słonecz|slneč|slunečn|solros|solsik|подсолнеч|ayçiçe|colza|raps|řepk';

/// Haram words of other languages. Runs on every text, because an English list
/// can hold a foreign word, but words that the English rules know are left to
/// them: only they understand "vegetarian bacon".
void _checkForeignText(
  String text,
  _Findings found, {
  required bool halalCertified,
}) {
  bool isForeign(RegExpMatch m) {
    final String word = _wholeWord(text, m);
    return !_gelatin.pattern.hasMatch(word) &&
        !_haram.any((_CompiledRule r) => r.pattern.hasMatch(word));
  }

  for (final (HalalForeignRule rule, RegExp pattern) in _foreign) {
    if (pattern.allMatches(text).any(isForeign)) {
      found.add(rule.term, rule.reason, HalalVerdict.haram);
    }
  }
  if (halalCertified) {
    return;
  }
  final List<RegExpMatch> gelatins = _foreignGelatin
      .allMatches(text)
      .where(isForeign)
      .toList();
  if (gelatins.isNotEmpty) {
    _addGelatin(
      found,
      sourceStated: gelatins.every(
        (RegExpMatch m) =>
            _foreignGelatinSource.hasMatch(_ownIngredient(text, m)),
      ),
    );
  }
}

String _wholeWord(String text, Match match) {
  int start = match.start;
  int end = match.end;
  while (start > 0 && _LETTER.hasMatch(text[start - 1])) {
    start--;
  }
  while (end < text.length && _LETTER.hasMatch(text[end])) {
    end++;
  }
  return text.substring(start, end);
}

final RegExp _LETTER = RegExp(r'\p{L}', unicode: true);

// ---------------------------------------------------------------------------
// Context of a match
// ---------------------------------------------------------------------------

bool _isHarmless(String text, Match match, _CompiledRule r) {
  final String before = text.substring(0, match.start);
  final String after = text.substring(match.end);
  if (r.notBefore?.hasMatch(before) ?? false) {
    return true;
  }
  if (r.notAfter?.hasMatch(after) ?? false) {
    return true;
  }
  if (_isNegated(text, match)) {
    return true;
  }
  if (r.clearedBy != null) {
    final String own = _ownIngredient(text, match);
    if (r.clearedBy!.allMatches(own).any((Match m) => m[0] != 'halal')) {
      return true;
    }
    if (r.rule.clearedBy.contains('halal') && _saysHalal(own)) {
      return true;
    }
  }
  switch (r.rule.group) {
    case HalalGroup.pork:
      return _isVegan(text, match);
    case HalalGroup.porkStyle:
      return _isVegan(text, match) ||
          _OTHER_ANIMAL.hasMatch(before) ||
          _saysHalal(_ownIngredient(text, match));
    case HalalGroup.alcohol:
      return _VINEGAR_AFTER.hasMatch(after) ||
          _DEALCOHOLISED_BEFORE.hasMatch(before) ||
          (_enclosingLabel(text, match.start)?.contains('vinegar') ?? false) ||
          RegExp(r'\balcohol[\s-]free\b|\bnon[\s-]alcoholic\b')
              .hasMatch(_ownIngredient(text, match));
    case HalalGroup.meat:
      return _isVegan(text, match) ||
          _MEAT_WORD_ONLY.hasMatch(after) ||
          _saysHalal(_ownIngredient(text, match)) ||
          _saysHalal(_enclosingLabel(text, match.start) ?? '');
    case HalalGroup.other:
      return r.rule.term == HALAL_CHEESE_TERM && _isVegan(text, match);
  }
}

/// "wine vinegar", "sherry wine vinegar", but not "wine and vinegar".
final RegExp _VINEGAR_AFTER = RegExp(
  r'^(?:\s+(?!and\b|or\b|with\b)\w+)?\s+vinegar',
);
final RegExp _DEALCOHOLISED_BEFORE = RegExp(
  r'(?:non[\s-]alcoholic|alcohol[\s-]free|de-?alcoholi[sz]ed)\s+(?:\w+\s+)?$',
);

/// "turkey ham", "beef bacon": not pork, but the other meat is still flagged.
final RegExp _OTHER_ANIMAL = RegExp(
  r'\b(?:turkey|beef|chicken|duck|lamb|veal|goat|mutton)\s+$',
);

/// "chicken flavour" and "duck egg" hold no meat, and neither does goat milk.
final RegExp _MEAT_WORD_ONLY = RegExp(
  r"^(?:'?s)?'?\s*(?:flavou?r|flavou?red|style|seasoning|taste|spice|eggs?\b|"
  r'milk|cheese|curd|yogh?urt|butter\b|cream\b)',
);

/// "vegan chicken pieces", "plant-based beef".
bool _isVegan(String text, Match match) =>
    _VEGAN_BEFORE.hasMatch(text.substring(0, match.start));
final RegExp _VEGAN_BEFORE = RegExp(
  r'\b(?:vegan|vegetarian|veggie|plant[\s-]based|meat[\s-]?free|meatless|'
  r'imitation|mock)(?:\s+[a-z-]+){0,2}\s+$',
);

/// "no pork", "free from alcohol", "gelatin free", "alcohol: 0%".
bool _isNegated(String text, Match match) =>
    _NEGATED_BEFORE.hasMatch(text.substring(0, match.start)) ||
    _NEGATED_AFTER.hasMatch(text.substring(match.end));
final RegExp _NEGATED_BEFORE = RegExp(
  r"(?:^|[^a-z])(?:no|non|zero|without|not contain(?:ing)?|n't contain|"
  r'free (?:from|of)|(?<![\d.,])0\s?%)'
  r'(?:\s+(?:any|added|artificial|animal))?[\s-]+$',
);
final RegExp _NEGATED_AFTER = RegExp(
  r'^(?:[\s-]+free\b(?![\s-]*(?:range|run|from))|'
  r'\s*[:(]?\s*0(?:[.,]0+)?\s?%)',
);

/// True if [text] claims to be halal, and does not deny it.
bool _saysHalal(String text) =>
    _HALAL_WORD.hasMatch(text) && !_HALAL_DENIED.hasMatch(text);
final RegExp _HALAL_WORD = RegExp(r'\b(?:halal|zabiha?h?|dhabiha?h?)\b');
final RegExp _HALAL_DENIED = RegExp(
  r"\b(?:non?|not|never|without|isn't)\b[\s\w-]{0,25}\bhalal|"
  r'\bhalal[\s:-]+(?:no\b|not\b|unknown|uncertified)',
);

const String _DELIMITERS = ',;.•|()[]{}:';

/// The one ingredient around [match]: the words up to the next comma or
/// bracket, plus what stands in brackets right after it. "Lecithin (soya)"
/// gives both words; "vegetable oil, gelatin" gives only "gelatin".
String _ownIngredient(String text, Match match) {
  int start = match.start;
  while (start > 0 && !_DELIMITERS.contains(text[start - 1])) {
    start--;
  }
  String before = text.substring(start, match.start);
  // "halal beef and chicken" is one claim, "vegetable oil and gelatin" is not.
  final int split = before.lastIndexOf(_JOINER);
  if (split >= 0 && !_HALAL_WORD.hasMatch(before)) {
    before = before.substring(split);
  }

  int end = match.end;
  while (end < text.length && !_DELIMITERS.contains(text[end])) {
    end++;
  }
  String after = text.substring(match.end, end);
  final int join = after.indexOf(_JOINER);
  if (join >= 0) {
    return before + match[0]! + after.substring(0, join);
  }
  if (end < text.length && '([:'.contains(text[end])) {
    final String close = switch (text[end]) {
      '(' => ')',
      '[' => ']',
      _ => ',',
    };
    int stop = text.indexOf(close, end + 1);
    if (stop < 0 || stop > end + 80) {
      stop = end + 80 > text.length ? text.length : end + 80;
    }
    after += ' ${text.substring(end + 1, stop)}';
  }
  return before + match[0]! + after;
}

final RegExp _JOINER = RegExp(
  r'\s(?:and|&|with|contain\w*|from concentrate)\s',
);

/// The words in front of the bracket that [position] stands in, or null:
/// "halal meat" for the chicken in "halal meat (beef, chicken)".
String? _enclosingLabel(String text, int position) {
  int depth = 0;
  for (int i = position - 1; i >= 0; i--) {
    final String c = text[i];
    if (c == ')' || c == ']') {
      depth++;
    } else if (c == '(' || c == '[') {
      if (depth == 0) {
        int start = i;
        while (start > 0 && !_DELIMITERS.contains(text[start - 1])) {
          start--;
        }
        return text.substring(start, i);
      }
      depth--;
    }
  }
  return null;
}

// ---------------------------------------------------------------------------
// E-numbers
// ---------------------------------------------------------------------------

/// E-numbers in [text] as upper-case codes ("E471", "E472A").
///
/// Reads "e471", "e 471", "e-472a", "e472(e)", "e120(ii)", Indian "INS 471",
/// and bare numbers after an additive class: "emulsifiers (322, 471)".
Set<String> _extractENumbers(String text) {
  final Set<String> codes = <String>{};
  void add(String number, String? suffix) {
    String s = suffix ?? '';
    s = s.replaceFirst(RegExp(r'(?:iv|v|i{1,3})$'), '');
    codes.add('E$number${s.length == 1 ? s.toUpperCase() : ''}');
  }

  for (final RegExpMatch m in _E_NUMBER.allMatches(text)) {
    add(m.group(1)!, m.group(2) ?? m.group(3));
  }
  for (final RegExpMatch m in _CLASS_NUMBERS.allMatches(text)) {
    for (final RegExpMatch n in _BARE_NUMBER.allMatches(m.group(1)!)) {
      add(n.group(1)!, n.group(2) ?? n.group(3));
    }
  }
  return codes;
}

/// The end excludes weights, such as the estimated sign read as "e 120 g".
final RegExp _E_NUMBER = RegExp(
  r'(?<![a-z0-9])(?:e|ins)(?:\s?no\.?)?[\s-]?(\d{3,4})'
  r'(?:\s?\(([a-z]{1,3})\)|([a-g]?(?:iv|v|i{1,3})?)(?![a-z0-9]))'
  r'(?!\s?(?:g|kg|mg|ml|cl|l|oz|lb)\b)',
);
final RegExp _CLASS_NUMBERS = RegExp(
  r'(?:emulsifier|colou?r|colou?ring|stabili[sz]er|thickener|gelling agent|'
  r'raising agent|leavening agent|acidity regulator|acid|antioxidant|'
  r'preservative|humectant|glazing agent|flavou?r enhancer|'
  r'flour treatment agent|improver|anti-?caking agent)s?'
  r'\s?[:(\[-]*\s?((?:(?:ins\s?)?\d{3,4}\s?(?:\([a-z]{1,3}\)|[a-g]?(?:iv|v|i{1,3})?)'
  r'(?![a-z0-9%.])\s?(?:,|&|and|;|/)?\s?)+)',
);
final RegExp _BARE_NUMBER = RegExp(
  r'(\d{3,4})(?:\s?\(([a-z]{1,3})\)|([a-g]?(?:iv|v|i{1,3})?)(?![a-z0-9]))',
);
