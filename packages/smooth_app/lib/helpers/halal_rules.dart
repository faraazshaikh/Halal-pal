/// The halal rules used by `halal_checker.dart`.
///
/// Edit these lists to change verdicts. A word is matched as a whole word, in
/// any letter case, with or without a plural "s", so only list the singular.
///
/// The rules follow the general-consensus view: pork, alcohol, blood, carmine
/// and gelatin with no stated source are not halal, and several emulsifiers,
/// enzymes and cheeses depend on their source. Review them before relying on
/// them.
library;

/// What a rule is about: it decides which contexts make a match harmless.
enum HalalGroup {
  /// Pork and blood: never cleared by a halal claim.
  pork,

  /// Cured meats that are pork unless another animal is named (ham, bacon).
  porkStyle,

  /// Alcoholic drinks and alcohol: "wine vinegar" is fine, for example.
  alcohol,

  /// Meat: halal only if slaughtered the halal way.
  meat,

  /// Everything else.
  other,
}

class HalalRule {
  const HalalRule(
    this.term,
    this.reason, {
    this.also = const <String>[],
    this.group = HalalGroup.other,
    this.relaxed = false,
    this.clearedBy = const <String>[],
    this.notBefore,
    this.notAfter,
  });

  /// Shown to the user, and matched in the text.
  final String term;
  final String reason;

  /// Other spellings and names that mean the same.
  final List<String> also;
  final HalalGroup group;

  /// True if the "Relaxed" setting stops this doubtful item from counting.
  final bool relaxed;

  /// Words that settle the question when they describe the same ingredient,
  /// such as "microbial" for rennet. Matched as the start of a word.
  final List<String> clearedBy;

  /// Regular expressions for harmless text just before / just after a match.
  final String? notBefore;
  final String? notAfter;
}

const String _ALCOHOL = 'Alcohol';
const String _PORK = 'Pork';
const String _USUALLY_PORK = 'Usually pork';

/// Always flagged as haram.
const List<HalalRule> HALAL_HARAM_RULES = <HalalRule>[
  // Pork and blood.
  HalalRule('pork', _PORK, group: HalalGroup.pork),
  HalalRule('pig', _PORK, group: HalalGroup.pork, also: <String>['piglet']),
  HalalRule('swine', _PORK, group: HalalGroup.pork),
  HalalRule('porcine', _PORK, group: HalalGroup.pork),
  HalalRule(
    'hog',
    _PORK,
    group: HalalGroup.pork,
    notAfter: r'^\s*(?:plums?|weed)',
  ),
  HalalRule('boar', _PORK, group: HalalGroup.pork),
  HalalRule(
    'lard',
    'Pork fat',
    group: HalalGroup.pork,
    also: <String>['lardon', 'lardoon'],
  ),
  HalalRule(
    'pork cut',
    _PORK,
    group: HalalGroup.pork,
    also: <String>[
      'boston butt',
      'dewlap',
      'trotter',
      'chicharron',
      'chicharrón',
      'pigskin',
    ],
  ),
  HalalRule('gammon', _PORK, group: HalalGroup.porkStyle),
  HalalRule('bacon', _PORK, group: HalalGroup.porkStyle),
  HalalRule('ham', _PORK, group: HalalGroup.porkStyle),
  HalalRule(
    'cured pork',
    _PORK,
    group: HalalGroup.porkStyle,
    also: <String>[
      'prosciutto',
      'pancetta',
      'guanciale',
      'speck',
      'coppa',
      'capicola',
      'culatello',
      'lonza',
      'nduja',
      "'nduja",
      'jamon',
      'jamón',
      'iberico',
      'ibérico',
    ],
  ),
  HalalRule(
    'serrano',
    'Usually serrano ham (pork)',
    group: HalalGroup.porkStyle,
    notAfter: r'^\s*(?:chil|pepper)',
  ),
  HalalRule(
    'spare rib',
    'Usually pork ribs',
    group: HalalGroup.porkStyle,
    also: <String>['sparerib'],
  ),
  HalalRule('salami', _USUALLY_PORK, group: HalalGroup.porkStyle),
  HalalRule('chorizo', _USUALLY_PORK, group: HalalGroup.porkStyle),
  HalalRule('pepperoni', _USUALLY_PORK, group: HalalGroup.porkStyle),
  HalalRule('mortadella', _USUALLY_PORK, group: HalalGroup.porkStyle),
  HalalRule('chipolata', _USUALLY_PORK, group: HalalGroup.porkStyle),
  HalalRule('bratwurst', _USUALLY_PORK, group: HalalGroup.porkStyle),
  HalalRule('suar', 'Pork (Hindi/Urdu)', group: HalalGroup.pork),
  HalalRule('khinzir', 'Pork (Arabic)', group: HalalGroup.pork),
  HalalRule(
    'blood',
    'Blood',
    group: HalalGroup.pork,
    also: <String>[
      'haemoglobin',
      'hemoglobin',
      'black pudding',
      'black botifarra',
    ],
    notAfter: r'^\s*oranges?',
  ),
  // Insect dye.
  HalalRule(
    'carmine',
    'Insect-derived dye (carmine)',
    also: <String>['cochineal', 'carminic acid'],
  ),
  // Alcohol.
  HalalRule(
    'alcohol',
    _ALCOHOL,
    group: HalalGroup.alcohol,
    notBefore:
        r'(?:sugar|cetyl|cetearyl|cetostearyl|stearyl|behenyl|fatty|lanolin|'
        r'benzyl|polyvinyl|polyhydric|oleyl|myristyl)\s*$',
  ),
  HalalRule(
    'wine',
    _ALCOHOL,
    group: HalalGroup.alcohol,
    also: <String>['rosé'],
  ),
  HalalRule(
    'beer',
    _ALCOHOL,
    group: HalalGroup.alcohol,
    also: <String>['stout', 'lager'],
    notBefore: r'(?:ginger|root)\s*$',
    notAfter: r'^\s*yeast',
  ),
  HalalRule(
    'ale',
    _ALCOHOL,
    group: HalalGroup.alcohol,
    notBefore: r'ginger\s*$',
  ),
  HalalRule('cider', _ALCOHOL, group: HalalGroup.alcohol),
  HalalRule('rum', _ALCOHOL, group: HalalGroup.alcohol),
  HalalRule('gin', _ALCOHOL, group: HalalGroup.alcohol),
  HalalRule(
    'port',
    'Alcohol (port wine)',
    group: HalalGroup.alcohol,
    notAfter: r'^\s*(?:salut|royal)',
  ),
  HalalRule('sherry', _ALCOHOL, group: HalalGroup.alcohol),
  HalalRule('vodka', _ALCOHOL, group: HalalGroup.alcohol),
  HalalRule(
    'whisky',
    _ALCOHOL,
    group: HalalGroup.alcohol,
    also: <String>['whiskey', 'whiskie', 'bourbon', 'scotch'],
    notAfter: r'^\s*bonnets?',
  ),
  HalalRule(
    'brandy',
    _ALCOHOL,
    group: HalalGroup.alcohol,
    also: <String>[
      'brandie',
      'cognac',
      'armagnac',
      'calvados',
      'grappa',
      'eau de vie',
      'eaux de vie',
      'eau-de-vie',
      'marc de bourgogne',
      'kirsch',
      'schnapps',
      'rakia',
    ],
  ),
  HalalRule(
    'liqueur',
    _ALCOHOL,
    group: HalalGroup.alcohol,
    also: <String>[
      'amaretto',
      'limoncello',
      'curacao',
      'curaçao',
      'triple sec',
      'cointreau',
      'creme de cassis',
      'crème de cassis',
      'creme de menthe',
      'crème de menthe',
      'irish cream',
      'advocaat',
      'sambuca',
      'baileys',
      'kahlua',
      'tia maria',
      'pelinkovac',
      'pastis',
      'ouzo',
      'arak',
    ],
  ),
  HalalRule(
    'maraschino',
    _ALCOHOL,
    group: HalalGroup.alcohol,
    notAfter: r'^\s*cherr',
  ),
  HalalRule(
    'liquor',
    _ALCOHOL,
    group: HalalGroup.alcohol,
    notBefore: r'(?:cocoa|cacao|chocolate)\s*$',
  ),
  HalalRule(
    'spirits',
    _ALCOHOL,
    group: HalalGroup.alcohol,
    also: <String>[
      'rectified spirit',
      'neutral spirit',
      'grain spirit',
      'distilled spirit',
    ],
  ),
  HalalRule(
    'fortified or sparkling wine',
    _ALCOHOL,
    group: HalalGroup.alcohol,
    also: <String>[
      'champagne',
      'prosecco',
      'cava',
      'marsala',
      'vermouth',
      'muscadet',
      'sauternes',
      'lillet',
      'sangria',
      'merlot',
      'chardonnay',
      'rioja',
    ],
  ),
  HalalRule(
    'madeira',
    'Alcohol (Madeira wine)',
    group: HalalGroup.alcohol,
    notAfter: r'^\s*(?:cake|sponge)',
  ),
  HalalRule(
    'other spirit',
    _ALCOHOL,
    group: HalalGroup.alcohol,
    also: <String>[
      'tequila',
      'mezcal',
      'absinthe',
      'absinth',
      'campari',
      'aperol',
      'cachaca',
      'cachaça',
      'angostura',
    ],
  ),
  HalalRule(
    'sake',
    _ALCOHOL,
    group: HalalGroup.alcohol,
    notBefore: r'for (?:the|your|its)\s*$',
  ),
  HalalRule('mirin', 'Contains alcohol', group: HalalGroup.alcohol),
  HalalRule('mead', _ALCOHOL, group: HalalGroup.alcohol),
  HalalRule('sharab', 'Alcohol (Hindi/Urdu)', group: HalalGroup.alcohol),
];

/// E-numbers always flagged as haram.
const List<HalalRule> HALAL_HARAM_E_NUMBERS = <HalalRule>[
  HalalRule('E120', 'Carmine / cochineal (insect-derived)'),
  HalalRule('E542', 'Edible bone phosphate (animal bones)'),
];

/// Gelatin is haram unless the text says what animal it comes from.
const Set<String> HALAL_GELATIN_E_NUMBERS = <String>{'E441', 'E428'};

/// Words that state the source of gelatin (then: doubtful, not haram, because
/// the source still needs verifying).
const List<String> HALAL_GELATIN_SOURCE_WORDS = <String>[
  'fish',
  'bovine',
  'beef',
  'cow',
  'plant',
  'vegetable',
  'vegan',
];

const List<String> _PLANT = <String>[
  'vegetable',
  'plant',
  'palm',
  'coconut',
  'soy',
  'sunflower',
  'rapeseed',
  'vegan',
];
const List<String> _NOT_ANIMAL = <String>[
  'microbial',
  'microbian',
  'vegetable',
  'vegetarian',
  'vegan',
  'non-animal',
  'non animal',
  'fermentation',
  'fermented',
  'plant',
  'fungal',
];
const List<String> _ALCOHOL_FREE = <String>[
  'alcohol free',
  'alcohol-free',
  'non-alcoholic',
  'non alcoholic',
  'halal',
];

const String _MEAT_REASON =
    'Meat: halal only if slaughtered the halal way (no halal label found)';
const String _SOURCE_UNKNOWN = 'Animal-derived: source animal unknown';
const String _NATURAL_REASON = 'May use alcohol or animal carriers';
const String _FLAVOURING_REASON =
    'Flavouring: source and any alcohol carrier not stated';
const String _CHEESE_REASON = 'May be made with animal rennet';
const String _FATTY_ACIDS = 'Emulsifier: animal or plant source';

/// Flagged as doubtful (mushbooh): the verdict depends on the source.
const List<HalalRule> HALAL_MUSHBOOH_RULES = <HalalRule>[
  // Enzymes and cheese.
  HalalRule(
    'rennet',
    'Animal rennet may come from non-zabiha animals',
    also: <String>['rennin', 'chymosin'],
    clearedBy: _NOT_ANIMAL,
  ),
  HalalRule(
    'pepsin',
    'Often pork-derived enzyme',
    also: <String>['pancreatin', 'trypsin'],
    clearedBy: _NOT_ANIMAL,
  ),
  HalalRule('lipase', 'Animal or microbial enzyme', clearedBy: _NOT_ANIMAL),
  HalalRule('animal enzyme', 'Enzyme from an unknown animal'),
  HalalRule(
    'enzyme',
    'Enzymes: animal or microbial source not stated',
    relaxed: true,
    clearedBy: _NOT_ANIMAL,
    notBefore: r'animal\s*$',
  ),
  HalalRule(
    HALAL_CHEESE_TERM,
    _CHEESE_REASON,
    relaxed: true,
    also: <String>[
      'cheddar',
      'mozzarella',
      'emmental',
      'emmentaler',
      'gouda',
      'edam',
      'brie',
      'camembert',
      'feta',
      'provolone',
      'mascarpone',
    ],
    clearedBy: _NOT_ANIMAL,
    notAfter: r'^\s*(?:flavou?r|cultures?)',
  ),
  HalalRule(
    'parmesan',
    'Traditionally made with animal rennet',
    relaxed: true,
    clearedBy: _NOT_ANIMAL,
    also: <String>[
      'parmigiano',
      'grana padano',
      'pecorino',
      'gruyere',
      'gruyère',
      'roquefort',
      'gorgonzola',
      'manchego',
    ],
  ),
  HalalRule('whey', 'Can be made with animal rennet', relaxed: true),
  // Additives written as words.
  HalalRule(
    'L-cysteine',
    'Can come from hair or feathers',
    also: <String>['cysteine', 'cystine'],
    clearedBy: _NOT_ANIMAL,
  ),
  HalalRule(
    'shellac',
    'Insect secretion; scholars differ',
    relaxed: true,
    also: <String>["confectioner's glaze", 'confectioners glaze'],
  ),
  HalalRule(
    'glycerin',
    'Animal, plant or synthetic source',
    relaxed: true,
    also: <String>['glycerine', 'glycerol'],
    clearedBy: _PLANT,
  ),
  HalalRule(
    'mono- and diglycerides',
    _FATTY_ACIDS,
    relaxed: true,
    // The checker writes every spelling of these as one of these words.
    also: <String>['monodiglyceride', 'diglyceride', 'monoglyceride'],
    clearedBy: _PLANT,
  ),
  HalalRule(
    'lecithin',
    'Usually soy, can be egg or animal',
    relaxed: true,
    clearedBy: <String>['soy', 'sunflower', 'rapeseed', 'canola', 'plant'],
  ),
  HalalRule(
    'stearate',
    'Animal or plant source',
    relaxed: true,
    also: <String>['stearic acid', 'magnesium stearate'],
    clearedBy: _PLANT,
  ),
  // Flavourings and carriers.
  HalalRule(
    'natural flavouring',
    _NATURAL_REASON,
    also: <String>['natural flavour', 'natural flavor', 'natural flavoring'],
    clearedBy: _ALCOHOL_FREE,
    notAfter: r'^\s*enhancer',
  ),
  HalalRule(
    'flavouring',
    _FLAVOURING_REASON,
    also: <String>['flavour', 'flavoring', 'flavor', 'aroma'],
    clearedBy: _ALCOHOL_FREE,
    notBefore: r'natural\s*$',
    notAfter: r'^\s*enhancer',
  ),
  HalalRule(
    'vanilla extract',
    'Usually made with alcohol',
    also: <String>['vanilla essence'],
    clearedBy: _ALCOHOL_FREE,
  ),
  HalalRule(
    'ethanol',
    'Alcohol used as a carrier or solvent',
    clearedBy: <String>['ethanol-free', 'ethanol free'],
  ),
  HalalRule(
    'ginger beer',
    'Some ginger beer is brewed with alcohol',
    also: <String>['ginger ale'],
    clearedBy: _ALCOHOL_FREE,
  ),
  HalalRule(
    'alcohol-free drink',
    'Alcohol-free wine or beer: scholars differ',
    also: <String>[
      'dealcoholised',
      'dealcoholized',
      'de-alcoholised',
      'de-alcoholized',
      'alcohol-free wine',
      'alcohol free wine',
      'non-alcoholic wine',
      'non alcoholic wine',
      'alcohol-free beer',
      'alcohol free beer',
      'non-alcoholic beer',
      'non alcoholic beer',
    ],
  ),
  // Animal fats and parts.
  HalalRule(
    'animal fat',
    'Animal fat: source animal unknown',
    also: <String>['animal shortening', 'dripping', 'schmaltz'],
  ),
  HalalRule(
    'tallow',
    'Animal fat: source animal unknown',
    also: <String>['suet'],
    clearedBy: _PLANT,
  ),
  HalalRule(
    'shortening',
    'Fat: can be animal or plant',
    clearedBy: _PLANT,
    notBefore: r'animal\s*$',
  ),
  HalalRule(
    'collagen',
    _SOURCE_UNKNOWN,
    clearedBy: <String>['fish', 'marine', 'plant', 'halal'],
  ),
  HalalRule(
    'bone',
    'Animal bones: source animal unknown',
    clearedBy: <String>['fish'],
    notAfter: r'^\s*less',
  ),
  HalalRule('casing', _SOURCE_UNKNOWN, clearedBy: _PLANT),
  HalalRule('castoreum', 'Beaver gland secretion'),
  HalalRule('isinglass', 'Fish-derived, used in wine and beer', relaxed: true),
  // Meat: halal only if slaughtered the halal way, which a label rarely says.
  HalalRule('chicken', _MEAT_REASON, group: HalalGroup.meat),
  HalalRule(
    'beef',
    _MEAT_REASON,
    group: HalalGroup.meat,
    also: <String>['cattle', 'oxtail', 'wagyu', 'steak', 'chuck', 'pastrami'],
    notBefore: r'(?:tuna|salmon|swordfish|fish|cauliflower|marlin)\s*$',
    notAfter: r'^\s*tomato',
  ),
  HalalRule(
    'lamb',
    _MEAT_REASON,
    group: HalalGroup.meat,
    also: <String>['mutton', 'hogget'],
    notAfter: r"^(?:'?s)?'?\s*lettuce",
  ),
  HalalRule(
    'turkey',
    _MEAT_REASON,
    group: HalalGroup.meat,
    // The country, not the bird.
    notBefore: r'(?:from|of|in|origin:?|grown in)\s*$',
  ),
  HalalRule('duck', _MEAT_REASON, group: HalalGroup.meat),
  HalalRule(
    'veal',
    _MEAT_REASON,
    group: HalalGroup.meat,
    also: <String>['calf', 'calves'],
  ),
  HalalRule('goat', _MEAT_REASON, group: HalalGroup.meat),
  HalalRule('sheep', _MEAT_REASON, group: HalalGroup.meat),
  HalalRule(
    'venison',
    _MEAT_REASON,
    group: HalalGroup.meat,
    also: <String>['deer', 'reindeer', 'elk', 'moose'],
  ),
  HalalRule(
    'poultry',
    _MEAT_REASON,
    group: HalalGroup.meat,
    also: <String>[
      'goose',
      'geese',
      'quail',
      'pheasant',
      'partridge',
      'pigeon',
      'guinea fowl',
      'ostrich',
    ],
  ),
  HalalRule(
    'other meat',
    _MEAT_REASON,
    group: HalalGroup.meat,
    also: <String>['rabbit', 'hare', 'bison', 'horsemeat', 'kangaroo'],
  ),
  HalalRule(
    'buffalo',
    _MEAT_REASON,
    group: HalalGroup.meat,
    notAfter: r'^\s*(?:milk|mozzarella|sauce|ricotta|butter)',
  ),
  HalalRule(
    'frog or reptile',
    'Most scholars do not allow it',
    also: <String>['frog', 'crocodile', 'alligator', 'snake'],
  ),
  HalalRule(
    'offal',
    _MEAT_REASON,
    group: HalalGroup.meat,
    also: <String>['liver', 'kidney', 'tripe', 'tongue', 'foie gras', 'pâté'],
    notBefore: r'(?:cod|fish|shark|monkfish)\s*$',
    notAfter: r'^\s*beans?',
  ),
  HalalRule(
    'sausage',
    'Sausage: the meat and slaughter are not stated',
    group: HalalGroup.meat,
    also: <String>[
      'merguez',
      'frankfurter',
      'hot dog',
      'botifarra',
      'saveloy',
      'meatball',
    ],
    notBefore: r'fish\s*$',
  ),
  HalalRule(
    'meat',
    _MEAT_REASON,
    group: HalalGroup.meat,
    notBefore: r'(?:coconut|crab|lobster|fish|clam|mussel|prawn|nut)\s*$',
    notAfter: r'^[\s-]*(?:substitute|alternative|analogue|replace)',
  ),
  HalalRule(
    'not halal certified',
    'The pack says it is not halal certified',
    also: <String>['not certified halal', 'non halal certified'],
  ),
];

/// The cheese rule is skipped when the list says how the rennet was made.
const String HALAL_CHEESE_TERM = 'cheese';

const String _POLYSORBATE = 'Polysorbate: fatty acid source unclear';
const String _ENHANCER = 'Flavour enhancer: may be animal-derived';
const String _WINE_ACID = 'Tartrate: often a by-product of wine';
const String _ESTER = 'Emulsifier: fatty acid source unclear';

/// E-numbers flagged as doubtful (mushbooh).
const List<HalalRule> HALAL_MUSHBOOH_E_NUMBERS = <HalalRule>[
  HalalRule('E153', 'Vegetable carbon: can be made from animal bones'),
  HalalRule('E322', 'Lecithin: usually soy, can be animal', relaxed: true),
  HalalRule('E334', 'Tartaric acid: often from wine', relaxed: true),
  HalalRule('E335', _WINE_ACID, relaxed: true),
  HalalRule('E336', _WINE_ACID, relaxed: true),
  HalalRule('E337', _WINE_ACID, relaxed: true),
  HalalRule('E353', 'Metatartaric acid: often from wine', relaxed: true),
  HalalRule('E422', 'Glycerol: animal or plant source', relaxed: true),
  HalalRule('E430', _ESTER, relaxed: true),
  HalalRule('E431', _ESTER, relaxed: true),
  HalalRule('E432', _POLYSORBATE, relaxed: true),
  HalalRule('E433', _POLYSORBATE, relaxed: true),
  HalalRule('E434', _POLYSORBATE, relaxed: true),
  HalalRule('E435', _POLYSORBATE, relaxed: true),
  HalalRule('E436', _POLYSORBATE, relaxed: true),
  HalalRule('E442', 'Ammonium phosphatides: glycerol source', relaxed: true),
  HalalRule('E470', _FATTY_ACIDS, relaxed: true),
  HalalRule('E470A', _FATTY_ACIDS, relaxed: true),
  HalalRule('E470B', _FATTY_ACIDS, relaxed: true),
  HalalRule('E471', 'Mono/diglycerides: animal or plant source', relaxed: true),
  HalalRule('E472', _FATTY_ACIDS, relaxed: true),
  HalalRule('E472A', _FATTY_ACIDS, relaxed: true),
  HalalRule('E472B', _FATTY_ACIDS, relaxed: true),
  HalalRule('E472C', _FATTY_ACIDS, relaxed: true),
  HalalRule('E472D', _FATTY_ACIDS, relaxed: true),
  HalalRule('E472E', _FATTY_ACIDS, relaxed: true),
  HalalRule('E472F', _FATTY_ACIDS, relaxed: true),
  HalalRule('E472G', _FATTY_ACIDS, relaxed: true),
  HalalRule('E473', _ESTER, relaxed: true),
  HalalRule('E473A', _ESTER, relaxed: true),
  HalalRule('E474', _ESTER, relaxed: true),
  HalalRule('E475', _ESTER, relaxed: true),
  HalalRule('E476', _ESTER, relaxed: true),
  HalalRule('E477', _ESTER, relaxed: true),
  HalalRule('E478', _ESTER, relaxed: true),
  HalalRule('E479B', _ESTER, relaxed: true),
  HalalRule('E481', _ESTER, relaxed: true),
  HalalRule('E482', _ESTER, relaxed: true),
  HalalRule('E483', _ESTER, relaxed: true),
  HalalRule('E484', _ESTER, relaxed: true),
  HalalRule('E491', _ESTER, relaxed: true),
  HalalRule('E492', _ESTER, relaxed: true),
  HalalRule('E493', _ESTER, relaxed: true),
  HalalRule('E494', _ESTER, relaxed: true),
  HalalRule('E495', _ESTER, relaxed: true),
  HalalRule('E570', 'Stearic acid: animal or plant source', relaxed: true),
  HalalRule(
    'E572',
    'Magnesium stearate: animal or plant source',
    relaxed: true,
  ),
  HalalRule('E626', _ENHANCER),
  HalalRule('E627', _ENHANCER),
  HalalRule('E628', _ENHANCER),
  HalalRule('E629', _ENHANCER),
  HalalRule('E630', _ENHANCER),
  HalalRule('E631', 'Disodium inosinate: often animal-derived'),
  HalalRule('E632', _ENHANCER),
  HalalRule('E633', _ENHANCER),
  HalalRule('E634', _ENHANCER),
  HalalRule('E635', _ENHANCER),
  HalalRule('E640', 'Glycine: can be animal-derived'),
  HalalRule(
    'E904',
    'Shellac: insect secretion; scholars differ',
    relaxed: true,
  ),
  HalalRule('E910', 'L-cysteine or wax esters: can be animal-derived'),
  HalalRule('E913', 'Lanolin: from sheep wool'),
  HalalRule('E920', 'L-cysteine: can come from hair or feathers'),
  HalalRule('E921', 'Cystine: can come from hair or feathers'),
  HalalRule('E1000', 'Cholic acid: from animal bile'),
  HalalRule('E1104', 'Lipase: animal or microbial enzyme'),
  HalalRule('E1105', 'Lysozyme: from egg white', relaxed: true),
  HalalRule(
    'E1518',
    'Triacetin: made from glycerol of unclear source',
    relaxed: true,
  ),
];

/// E-numbers that are the same thing as a word rule. If the label writes the
/// word ("soya lecithin"), the word decides and the E-number that Open Food
/// Facts adds on its own (E322) is not listed as well.
const Map<String, String> HALAL_E_NUMBER_WORDS = <String, String>{
  'E120': 'carmine',
  'E322': 'lecithin',
  'E422': 'glycerin',
  'E471': 'mono- and diglycerides',
  'E570': 'stearate',
  'E572': 'stearate',
  'E904': 'shellac',
  'E920': 'L-cysteine',
  'E921': 'L-cysteine',
  'E1104': 'lipase',
};

/// Haram words in other languages, for lists the app cannot read as English.
/// They only ever add a haram result; a foreign list never becomes green
/// because nothing in here matched.
class HalalForeignRule {
  const HalalForeignRule(this.term, this.reason, this.pattern);

  final String term;
  final String reason;

  /// Regular expression on the lower-case text. `\b` does not know letters
  /// such as "é", so use `(?<!\p{L})` and `(?!\p{L})`.
  final String pattern;
}

const List<HalalForeignRule> HALAL_FOREIGN_HARAM = <HalalForeignRule>[
  HalalForeignRule(
    'pork',
    'Pork (named in another language)',
    r'schwein|schinken|(?<!\p{L})speck|spanferkel|'
        r'(?<!\p{L})porc(?:in|ine|ins|ines|s)?(?!\p{L})|jambon|saindoux|'
        r'(?<!\p{L})lard(?:ons?|s)?(?!\p{L})|(?<!\p{L})bacon|'
        r'(?<!\p{L})cerdos?(?!\p{L})|jam[oó]n|tocino|panceta|'
        r'maiale|(?<!\p{L})suin[oaie](?!\p{L})|(?<!\p{L})strutto|prosciutt|'
        r'pancetta|guanciale|mortadella|'
        r'wieprz|smalec|szynk|(?<!\p{L})boczek|(?<!\p{L})boczk|s[łl]onin|'
        r'varken|(?<!\p{L})spek(?!\p{L})|(?<!\p{L})reuzel|'
        r'(?<!\p{L})svin|fläsk|flæsk|(?<!\p{L})skink[ae]|'
        r'(?<!\p{L})sian(?!\p{L})|(?<!\p{L})sianli|sianihr|kinkku|pekoni|'
        r'(?<!\p{L})porco|toucinho|presunto|su[ií]n[oa]|(?<!\p{L})banha|'
        r'vepř|bravč|šunk|(?<!\p{L})slanin|svinj|pršut|'
        r'sert[ée]s|diszn[óo]|szalonn|(?<!\p{L})sonk|'
        r'sealih|seara|(?<!\p{L})peekon|cūk|kiaul|'
        r'свин|шпик|бекон|(?<!\p{L})сало(?!\p{L})|χοιρ|'
        r'domuz|خنزير|सूअर|सुअर|돼지|豚|猪|豬|ポーク|ベーコン|ハム|火腿|पोर्क|بیکن|سؤر|سور کا|'
        r'(?<!\p{L})babi(?!\p{L})|(?<!\p{L})heo(?!\p{L})|'
        r'couenne|cotenn|(?<!\p{L})lard[oi](?!\p{L})|capocollo|'
        r'spekje|(?<!\p{L})zwoerd|(?<!\p{L})[sș]unc[aă]|(?<!\p{L})papada|'
        r'karkówk|skwark|tocinet',
  ),
  HalalForeignRule(
    'alcohol',
    'Alcohol (named in another language)',
    r"(?<!sans )(?<!vinaigre d[e' ])(?<!vinaigre d')alcool(?!\p{L})|"
        r'(?<!ohne )(?<!bez )(?<!uden )(?<!utan )(?<!uten )'
        r'alkohol(?!\s?-?(?:frei|fri|free|sav|essig|ättika))|'
        r'(?<!sin )(?<!vinagre de )(?<!\p{L})alcohol(?!\p{L})|'
        r'(?<!sem )(?<!vinagre de )álcool|'
        r'(?<!senza )(?<!aceto di )(?<!aceto d.)(?<!\p{L})alcol(?!\p{L})|'
        r'(?<!\p{L})(?<!vinaigre de )(?<!vinaigre du )(?<!raisins de )'
        r'vin(?! aigre)(?!\p{L})|'
        r'(?<!\p{L})(?:weiß|weiss|rot|süß|port|schaum|likör|perl)?wein(?!\p{L})|'
        r'(?<!\p{L})(?<!vinagre de )(?<!aceto di )(?<!aceto da )vino(?!\p{L})|'
        r'(?<!\p{L})(?<!vinagre de )vinho(?!\p{L})|(?<!\p{L})wino(?!\p{L})|'
        r'(?<!\p{L})wijn(?!\p{L})|(?<!\p{L})viini(?!\p{L})|'
        r'(?<!\p{L})bier(?!\p{L})|(?<!levure de )bi[eè]re(?!\p{L})|'
        r'(?<!lievito di )(?<!\p{L})birra|'
        r'(?<!levadura de )(?<!\p{L})cerveza|(?<!\p{L})cerveja|'
        r'(?<!\p{L})piwo(?!\p{L})|(?<!\p{L})rh?um(?!\p{L})|cognac|konjak|'
        r'kirsch(?:wasser)?(?!\p{L})|armagnac|calvados|'
        r'(?<!\p{L})lik[öo]r|liqueur|(?<!\p{L})licor(?!\p{L})|liquore|likier|'
        r'whisky|(?<!\p{L})[vw]odka|marsala(?!\p{L})|absinth|ximenez|'
        r'(?<!\p{L})marc(?!\p{L})|weinbrand|kognak|co[ñn]ac|champagn|'
        r'champán|(?<!\p{L})sekt(?!\p{L})|(?<!\p{L})sidra|(?<!\p{L})jerez|'
        r'(?<!\p{L})ron(?!\p{L})|anisette|wermut|verm[uú]t?(?!\p{L})|'
        r'eierlikör|(?<!\p{L})(?:reis|apfel|rosé)wein|'
        r'(?<!\p{L})вин[оа](?!\p{L})|спирт|алкогол|коньяк|(?<!\p{L})ром(?!\p{L})|'
        r'(?<!\p{L})şarap(?!\p{L})|(?<!\p{L})alkol(?!\p{L}|s[uü]z)|كحول|خمر|نبيذ|'
        r'शराब|अल्कोहल|इथेनॉल|酒精|洋酒|ワイン(?!ビネガー)|アルコール|みりん|料酒|白酒',
  ),
  HalalForeignRule(
    'blood',
    'Blood (named in another language)',
    r'(?<!\p{L})sang(?!\p{L})|(?<!\p{L})blut(?!orange)|schweineblut|'
        r'(?<!\p{L})sangre(?!\p{L})|(?<!\p{L})sangue(?!\p{L})|'
        r'(?<!\p{L})krew(?!\p{L})|(?<!\p{L})bloed(?!\p{L})|'
        r'(?<!\p{L})кров[ьи](?!\p{L})|(?<!\p{L})boudin noir',
  ),
  HalalForeignRule(
    'carmine',
    'Insect-derived dye (named in another language)',
    r'[ck]armin|cochenille|cochinilla|cocciniglia|koszenil|košenil|кармин',
  ),
];

/// Gelatin in other languages, with the words that state a source.
const String HALAL_FOREIGN_GELATIN =
    r'g[eé]latin|[żzž]elat[iy]n|jelatin|zselatin|gelatyn|liivate|'
    r'желатин|ζελατ[ιί]ν|جيلاتين|जिलेटिन|ゼラチン|明胶|젤라틴';
const String HALAL_FOREIGN_GELATIN_SOURCE =
    r'poisson|fisch|pesce|pescado|peixe|ryb|vis(?!\p{L})|рыб|bal[ıi]k|'
    r'(?<!\p{L})b(?:oeuf|œuf|ovin)|(?<!\p{L})rind|wołow|bydl|говя|vacuno|'
    r'v[ée]g[ée]tal|pflanz|halal|حلال|हलाल';
