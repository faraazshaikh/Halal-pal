/// Words that tell the halal checker whether it can read an ingredient list.
///
/// The ingredient words are the English names in the ingredient and additive
/// lists of Open Food Facts (https://world.openfoodfacts.org, available under
/// the Open Database License), without the words that are more common in
/// other languages, plus everyday label words.
library;

Set<String> _words(String text) => text.split(RegExp(r'\s+')).toSet();

/// Words found on labels in English that say nothing about the ingredients:
/// "see pack" must not count as an ingredient list.
final Set<String> HALAL_NEUTRAL_WORDS = _words(
  '''
added advice africa agriculture alcoholic all allergen allergens allergy also
america american and any applicable approx approximately are argentina
australia austria available average bangladesh been before belgian belgium
best bold brazil britain british can canada certified chile china chinese
colombia contain contained containing contains content contents cool countries
country cup denmark drained dry dutch each ecuador egypt england equipment
equivalent european facility factory farming finished for four france free
french from german germany ghana gram grams greece greek grown halal handle
handles handling has have hungary including india indian indonesia information
ingredient ingredients into ireland irish israel italian italy its japan
japanese keep kenya label least less line list made malaysia manufacture
manufactured maximum may mexico minimum more morocco necessary net netherlands
nil non none norway not nuts-containing one organic organically origin origins
other others our pack packaging packed pakistan per percent permitted peru
pinch place poland polish portugal prepared produced producer product products
proportion proportions refrigerated required romania scotland see serve
serving some source sourced spain spanish storage store suggested suitable
sweden switzerland tablespoon tablespoons tbsp teaspoon teaspoons thai
thailand than that the their these this those three total trace traces tsp
turkey turkish two union unknown usa use used using variable various vegans
vegetarians vietnam wales weight when where which with you your zabiha zealand''',
);

/// Everyday words of other languages. One of them weighs as much as two
/// unknown words, because "carbonate de calcium" is not English.
final Set<String> HALAL_FOREIGN_WORDS = _words('''
aceite acqua agua air apă au aus aux av avec azúcar açúcar beurre bloem carne
con cukier cukor cukr daging das de degli dei del della delle der des di die
dos du eau een el em et farina farine farinha fleisch foie fra fromage garam
gli gras gula harina het huile hvedemel ile lait las latte le leche leite les
los med mehl melk met milch minyak mit mięso mjölk mouka muối mælk mąka nước
och og olej olio para por poudre sal sale salz sare sekä sel socker sokeri su
sucre suiker sukker suola só sól sůl til tuz uit und van vand vatten ve vesi
vetemjöl viande vin vinho vino voda von víz wasser water- wein woda zahăr ze
zout zucchero zucker óleo öl đường şeker''');

/// English ingredient words.
final Set<String> HALAL_INGREDIENT_WORDS = _words('''
abalone abietate abiyuch abondance absinth absinthe acai acerola acesulfame
acetate acetates acetic acetone acetyl acetylated achillea achiote acid
acidified acidifier acidity acidophilus acids acidulant ackee acorn
actiregularis active acyl additives adipate adipic adjunct adjusting
adjustment advantame advocaat adzuki aegina aerating african agar agathi agave
age aged agen agent agents agglomerated aging aioli ajvar ajwa ajwain akee
alanin alanine alaskan albacore albumen albumin alchemilla alcohol alderwood
aleppo alexandria alfalfa algae algal alginate alginic alitame alkali alkaline
alkalized alkannin alkest allium allspice allura almond almonds aloe alpha
alpina alpine alps alum aluminium aluminosilicate aluminum alvaiázere amaranth
amarena amaretto amber ambert amchur americanus amidated amide amino amla
ammonia ammonical ammonium amontillado amylase ancho anchovies anchovy
angelica anglaise angler anglerfish angostura angus anhydrous animal animalis
anionic anise aniseed aniseseed anjou annatto annuum anoxomer antelope
anthocyanin anthocyanins anti antibrowning anticake anticaking antifoaming
antimicrobial antimould antimycotic antioxidant antioxidants antirope apo
apocarotenal appertised appertized apple apples apricot apricots aqua aqueous
arabic arabinogalactan arabinosus arachis arbequina arctic arctium
arctostaphylos argan argentine argentinian argentinus arginate arginine argon
argus arhar armagnac aroma aromatic around arrack arrowhead arrowroot
arrowtooth artichoke artificial arugula arvense asafoetida asclepias
ascophyllum ascorbate ascorbic ascorbyl ashbya ashitaba ashwagandha asiago
asian asp asparagus aspartame aspartate aspartic aspartyl
aspartylphenylalanine aspic assu astaxanthin asuccin atar atlantic atta
aubergine auricula auricularia autolysed autolyzed auvergne avocado avocadoes
azodicarbonamide azorubin azorubine azuki açaí babassu babić baby bacillus
bacon bacteria bacterial bacteriophage badaam badia baguette bajra bakeapple
baked baker bakers baking balm balsam balsamic baltic bamboo banana bar
barbados barbecue bark barley barn barnyard bartlett basa based basella basic
basil basmati bass bastardo batavia batavian bathua batter bay bayleaf bayonne
bean beans beansprouts bear bearberries bearberry bearded bearnaise beaten
beaufort beaver bechamel bee beebrush beech beechnut beechwood beeechnuts beef
beefsteak beer bees beeswax beet beetroot bell bellies belly belt beluga
bengal bentonite benzenediol benzenemethanol benzoate benzoic benzoin benzole
benzoyl benzyl bergamot bernsteinsaeure bernsteinsaure berries berry besan
beta betaglucan betanin betel betula beurré bha bht bib bicarbonate
bifidobacterium bifidum bifidus big bigeye bighead bilberries bilberry binder
binding bionda biotin biphenyl birch bird biscuit biscuits bisglycinate
bisulphate bisulphite bitartrate bitter bittern bitters bixin black
blackberries blackberry blackcurrant blackcurrants blackeye blackeyes
blackline blackthorn blade blakeslea blanched blatina bleached bleaching blend
blended blonde blood bloody blossom blue blueberries blueberry bluefish
blueline boabab boar boat body bodying bogdanuša bogue boiled boiling bok
bolete boletus bolognese bon bone boned bones bonito bonnet boracic borage
borate borax borealis boric borlotti boron bosc boston botifarra bottle
bottled bottom bouillon bourbon boysenberries boysenberry bractechlamys brains
braised brajda brajdica bramley bran brandy brassica bratkovina brazilian
bread breadcrumb breadcrumbs breadfruit breading breadnut bream breams breast
bred bresaola bresse bretzel brew brewed brewer brewing briar brie brier brik
brillantcarmoisin brilliant brine brined brioche brioches brittany brittle
broad broadbean broadleaf broccoli broccolii broccolo broken bromate bromated
brominated bronze broth broths brown browning brugnon brussels bryndza
buckrams buckthorn buckthorns buckwheat buffalo buffer buffered buffering bulb
bulgar bulgaricus bulgur bulk bulking bull bullhead bullocks bun bunch
bunching buns burbot burdock burger burnet bush butandisaeure butane
butanedioic butanedioique butanedionic butenedioic butt butter butterfat
butterfish buttermilk butternut butters button butylated butylhydroxinon
butyrate béarn béarnaise béchamel cabbage cabernet cachaca cachaça cactus
caffeine cage caged cake cakes caking calabash calamansi calamine calcareum
calcium calciumcitrate cale calf calico california californian calluna
calvados camargue camel camelina camembert camomile campari canadian
candelilla candidum candied candy cane canephora canned cannellini canola
cantal cantaloupe cantharelle cantharellus canthaxanthin cap cape capelin
capers caplin capped capric caprylic capsanthin capsicum capsorubin capsule
carambola caramel caramelised caramelized caraway carbamide carbomer carbon
carbonate carbonated carbonates carbonating carbonation carbonic carboxy
carboxymethyl carboxymethylcellulose carboxyphenethyl cardamom cardamomum
cardamon cardoon cardoons cargo caribbean caribou carignan carissa carmines
carminic carmoisine carnaroli carnauba carnitine carob carobin carom carotenal
carotene carotenes carotenic carotenoids carp carpathian carrageen carrageenan
carrier carrot carrots cartenoids carthamus casaba casei casein caseinate
cashew cashewnut cashews casing casings cassava cassia castelnaudary caster
castor category catsup caul cauliflower caustic cava cavendish caviar cayenne
celeriac celery cellophane cells cellulase cellulose celtic celtuce cep
cephalopod cereal cereals cetearyl cetyl ceylon chain chalcogramma chalk
chamaemorus chamomile champagne chana chanterelle chaource char chard
chardonnay chards chargrilled chasselas chavignol chayote chayotte cheddar
cheek cheese cheeses cherimoya cherries cherry cherrywood chervil chesnut
chesnuts chestnut chestnuts chia chick chickasaw chicken chickend chickens
chickling chickpea chickpeas chicory chilean chilensis chili chilies chilled
chilli chillies chinensis chinotto chipolata chipotle chips chive chives
chlorella chloride chlorine chloropentafluoroethane chlorophyll chlorophyllin
chlorophyllins chlorophylls choco chocolate choi chokeberry cholecalciferol
cholic choline chop chopped chops chorizo chorizos chow choy chromic chromium
chrysanthemum chrétien chub chuck chuka chukandar chum chunk chunks churned
chutney cibarius cicerchia cider cinammon cinnamon cinsault cinsaut cisco
citranaxanthin citrate citrates citric citrulline citrus clam clams clarified
clarkii class clementine clementins clingstone clotted clotting cloudberries
cloudberry clouding cloudy clove clover cloves clumping coagulans coagulating
coagulum coarse coarsely coated coating cobalamin cochineal cockles cocoa
coconut cod codfish coffea coffee coffees cognac coho cointreau cola colby
cold colewort collagen collard colloidal colophane colophony color colored
colorful coloring colorings colors colour colourant colourants coloured
colouring colours comminute comminuted common complete complex complexes
compound compressed comté concentrate concentrated concentrates concord
condensed condiment condiments conditioner cone coneflower confectioner
confectionery conference conger control controls convolvulus cooked cookie
cookies cooking copolymer coppa copper copra coral corchorus corevaporated
coriander corinthian corn cornflakes cornflour cornflower cornichon cornichons
cornmeal cornsalad cornstarch corrector corsican corvina cos cotija cottage
cotton cottonseed courgette cous couscous covered coverly cow cowberries
cowberry cowpea cowpeas cows cowslip crab crabapples crabmeat cracked crambe
cranberries cranberry crangon crassostrea craterellus crayfish cream creamed
creamer creaming creams creamy creatine cremogenate cremoris crepe crepes
cresol cress cripps crisp crispbread crisped crispies crisps crispy croaker
crocant crospovidone cross crosslinked crottin crouton croutons crucian crude
crudités crumb crumbled crumbs crunchy crushed crushing crust crustacean
crustaceans cryptoaxanthin cryptoxanthin crystal crystalline crystallised
crystallization crystallized crystals crêpe crêpes cube cubed cubes cucumber
cucumbers cultivated culture cultured cultures cumcumber cumin cup cupric cupu
curacao curcumin curdlan curdled curds cured curing curly currant currants
curry cusk custard cut cutlet cuts cuttlefish cyamopsis cyanidin
cyanocobalamin cyanocobalamine cyclamate cyclamates cyclamic cyclodextrine cys
cysteine cystine dab daikon dairy dal dalmate damson dandelion darf dark dashi
dashimaki date datem dates deactivated debit decaffeinated decene decorative
deep deepwater deer defatted defoaming deglutenised deglutenized dehulled
dehydrated dehydroacetate dehydroacetic delbrueckii delicious delphinidin
demerara demineralised demineralized density dentex deodorised deodorized
derivatives desalted desiccated dessert devitalised dew dewberries dewberry
dewlap dexpanthenol dextrin dextrinated dextrose diacetate diacetyl
diacetyltartaric diammonium dibasic dicalcium dicarbonate dicarbonic diced
dichlorodifluoromethane dienoate dietary diglutamate diglyceride diglycerides
dihydrochalcone dihydrofumaric dihydrogen dihydrogenpyrophosphate
dihydroxybutanedioic dihydroxypropane dihydroxysuccinic dijon dijonnaise dill
diluent dimagnesium dimethicone dimethyl dimethylpolysiloxane diol dioxide
dipalmitate diphenyl diphosphate dipotassic dipotassium directly disaccharide
dishcloth disodium dispersing disphosphate distant distarch distilled
disulphite ditertiary dmdc dobričić dock dodecyl dog dolichos donacium donkey
donors donut dosidicus double doucette dough dragées dressing dried drinde
drink drinking drinks dripping drizzle drnekuša drops drum drumstick drying
duck dulse durian durum dusting duvaucelii dye ear easy eating edam edamame
edible edodes edta edulis edwardsianus egg eggplant eggs eglantine egyptian
einkorn elaichi elder elderberries elderberry elderflower elderflowers eledone
element elemental elettaria elk emmental emmer emu emulsifer emulsifier
emulsifiers emulsifying emulsion encapsulating endive endives ene english
enhanced enhancer enhancers enoki enokitake enriched enriching ente
enzymatically enzyme epazote eppaw epsom equisetum erecta ergocalciferol eruca
erucic erythorbate erythorbic erythorbin erythritol escallop escalope escarole
escolar espagnole espelette essence essential essentiale ester esterified
esters ethanedicarboxylic ethanoate ethanoic ethanol ethoxylated ethoxyquin
ethulose ethyl ethylcellulose ethylene ethylenediaminetetraacetate
ethylenesuccinic ethylmethylcellulose ethylparaben ethylvanillin etinyung
eucalyptus eureka evaporated everlast evêque ewe ewes exhausted exotic
expeller expressed external extract extracted extraction extractive
extractives extracts extrudate extruded extrusion exxx eye eyed faba fairy
faiselle falafel family fan farm farmed farmers fast fat fats fatty fava fed
feed feijoa fennel fenugreek ferment fermented fern ferric ferrocyanide
ferrous feta fetticus fiber fibers fibre fibres fiddlehead field fig figs
filbert filberts filet filler fillet fillets filling film filmjölk filo
filtered filtrate fine finegrained finely finger fingers finishing fir
firewood firewoord firm firmed firming first fischer fish fishes five fixative
flageolet flageolets flake flaked flakes flame flat flatbread flatleaf
flavaxin flavin flavor flavored flavoring flavorings flavors flavour flavoured
flavouring flavourings flavours flavoxanthin flax flaxseed floret florets
florida flounder flour flours flower flowered flowers fluid fluoride flying
foam foaming folacin folate folic follow fond fondant fontal fontina food
foods foot forest formaldehyde formate formiate formic forming formula
fortified fourme foxberries foxberry foxtail fractionated fradiae fragaria
franc frankfurter freekeh freeze fresh freshly freshness freshwater fried
fries frigate friggitelli friggitello frik frillice frog frosted frosting
frostings frozen fructo fructooligosaccharid fructooligosaccharide fructose
fruit fruits fruitwood fruticosus fry frying fuciformis fucus fudge fuki full
fully fumarate fumaric fungi fungistatic fungus gai gala galacto galactose
galactosidase galangal galia gallate gallic galloprovincialis gamba game gamma
gammarus gamme gandules garbanzo garden gardenia garfish garland garlic
garnacha garni garofa garpike garrofin gdl gel gelatin gelatine gelatinization
gelatinized gelifier gellan gelling gelose gene genoese geographical germ
germinated gewürztraminer gex ggn ghatti ghee gherkin gherkins giant gigas
gilthead gin ginger gingerbread ginkgo ginseng giri gizzard glacé glass
glasswort glaucum glaze glazing globe glory gloucester glucan glucane glucitol
glucoligosaccharide glucomannan gluconate gluconic glucono gluconolactone
glucose glucoside glucosylated glucuronolactone glue glutamate glutamic
glutamine gluten glutinous glycan glycerides glycerin glycerine glycerol
glycerophosphate glyceryl glycine glycol glycolipids glycoside glycosides
glycyrrhizin gmo goat goatmilk goats gobō gochugaru goji golden goldenberries
goldenberry gomashio gomasio goose gooseberries gooseberry gordal gorgonzola
gossypii gouda gourd grade graft graham grain grains gram grana granny granola
granulated granulatus granules grape grapefruit grapes grass grasspea grated
graviola gravy gray grease great greater green greengage greenland greens
grenache grenadier grenadine grey griffonia grilled grist grit grits grk
groats grolleau ground groundcherries groundcherry groundnut groundnuts
grouper gruyere grünkern guacamole guaiacum guaicum guajillo guanciale
guanosine guanylate guanylic guar guarana guava guavas gud guinea gum gungo
gunpowder gur gurnard gut guérande gypsum gâtinais habanero habichuelas
haddock haemoglobin hake half halibut halkidiki halloumi halved halves ham
hand hard hardened hardwood harissa hartshorn hass havarti hawaii hawaiian
haymilk hayward hazelnut hazelnuts hcfs head heads heart hearts heat heavy
hedgehog helda helium helveticus hemicellulase hemicellulose hemimorphite
hemoglobin hemp hen hens heptonolactone heptylparaben herb herbal herbs
herring heterocarpus hexa hexacyanomanganate hexahydrate hexametaphosphate
hexamethylene hexamethylenetetramine hexamine hexanedioic hexyl
hexylresorcinol hibiscus hickory hickorynut high highbush highly himalayan
hing hip histidine hmb hog hogberry hoisin hoki hom homarus home hommus
homogenised homogenized honey honeydew honeys honjozo hop hops horn horned
hornwort horse horseradish horsetail hot houmous household hpmc huckleberries
huckleberry hull hulled hulls humboldt humectant humectants hummus hungarian
husk husked hvp hyacinth hydrate hydrated hydrocarbon hydrochloric
hydrochloride hydrogen hydrogenated hydrolised hydrolized hydrolysate
hydrolysed hydrolyzate hydrolyzed hydroxide hydroxides hydroxocobalamin
hydroxybiphenyl hydroxybutanedioic hydroxylated hydroxymethylbutyrate
hydroxypropane hydroxypropanoic hydroxypropyl hydroxypropylcellulose
hydroxypropylmethylcellulose hydroxytoluene hypogaea hypromellose iberian ice
iceberg iced icicle icing idared identical iii ika illex illipe imazalil
imitation imleria immature immortelle imo imported improver inactive
indanthrene indanthrone indication indigo indigotine industrial inedible
inermis infant inflated infused infusion inhibitor ink inorganic inosinate
inosinic inositol ins inside instant intense interacted interesterified
intestine inulin invert invertase inverted iodate iodide iodine iodised
iodized iraty irishmoss iron irradiated irradiation isinglass isoascorbic
isobutane isobutyrate isoglucose isolate isolated isoleucine isomalt isomalto
isomaltooligosaccharide isomaltose isomaltulose isopropyl ivory jack jackfruit
jaggery jalapeno jam jambolan james japonica jarlsberg jasmine jasminoides
java jelly jellyfish jerusalem jew jodenkoeken jordani jowar judea juice
juices jujube julienne juniper jurkovica jute jícama kadaya kaffir kai kailan
kaki kalamata kalamon kale kalonji kalooteh kalute kaluteh kamaboko kangaroo
kangkong kanpyo kanten kanzuri kaolin karaya kasha kashmiri katilo katsuobushi
kefir kelp kenta kephir kernel kernels keta ketchup khaki khidri khorasan
khudri kibbled kidney kidneys kikurage kimchi king kipper kirsch kiwano kiwi
kiwifruit kloteh knob knobs knotberries knotberry knoutberry knuckle kodo
kohlrabi koji kola komatsuna kombu kombucha kombuncha konjac korean koroneiki
kosher krill krinkrin krispies krizol ktpp kullo kulthi kumquat kumquats kuri
kvass kyona kłodawa kōji lablab lacinato lactarius lactarus lactase lactate
lactic lacticaseibacillus lactiplantibacillus lactis lactit lactitol
lactobacillus lactobionate lactococcus lactoflavin lactoflavina lactoflavine
lactone lactose lactositol lactylate lactylated lady ladyfinger ladyfingers
laguiole lake lamb lambrusco laminaria lan lancashire land langres langustas
lanolin lard lardon lardoon lardoons large lasagna lasagne laurel lauric
laurilsulfate lauroyl lauryl lavander lavender laver leaf leafy lean leaved
leaven leavening leaves leccinum lecithin lecithines lecithins leek leg legs
legume leicester lemon lemonade lemonades lemongrass lentil lentils lentinula
lentinus lepidium lettuce lettuces leucine leuconostoc licorice light lightly
like lillet lime limoncello linden linear ling lingcod lingonberries
lingonberry lingot linguine linked linoleic linseed linseeds lion lipase
lipolityca liqueur liquid liquor liquorice litchis litholrubine lithothamnium
litopenaeus little livarot live liver livers lobster lobsters local locust
loganberries loganberry loin lollo longan longum loquat lotus lovage low
lowfat luchon lucuma luffa lukewarm lukuma lulo lumpfish lumpsucker lung lupin
lupine lupines lupini lutein luteus lychee lycopene lyle lyles lysine lysozyme
maasdam maca macadamia macaroni mace macerate machine mackerel madeira
magnatum magnesia magnesium magnesiumdihydrogenphosphate
magnesiumhydrogenphosphate magnesiumphosphate magwort mahi mahimahi maida
maintain maitake maize makrut mala malabar malaceous malanga malate malates
malbec mali malic mallow malt malted maltitol maltodextrin maltodextrins
maltol maltose malvasia malvidin mam mamey mammy mamra manchego mandarin mane
manganese manganous mangetout mango mangoes manioc mannan mannitol manseng
mantis mantle manuka maple maracuja maramalade maraschino marasovka maraškin
maraština marc marcellin marcona mareština margarine marigold marinade
marinated marine marjoram marmalade maroille maroilles marrow marrowfat marsh
marshmallow marzano marzipan masala mascarpone mashed masoor mass masur matar
matcha mate matki matoke matokee matoki matpe matsutake mature matured
maturing maté maure mayonnaise mazafati mct meadowsweet meal meat meatball
meatballs meaux mechanically mediterranean medium medjool medlar megaterium
megrim mein melado melding melon melted melting melun menaquinone menhaden
menthol mercaptopropanoic mercaptopropionic merguez meringue merling merlot
mesenteroides mesodesma mesquite metabisulfite metabisulphite metal
metaphosphate metasilicate metatartaric methacrylate methanal methanoic
methionine methoxycarbonyl methoxycarbonylphenethyl methyl methylcarbinol
methylcellulose methylcobalamin methylethylene methylfolate methylparaben
methylphenylpolysiloxane methylsulfonylmethane meunier mexican meyenii
microbial microcrystalline microfiltered microfiltrated microflora
micromesistius microspora microwaved middlings mignon mild mildly milk milkcap
milkfat milkfish milled millefolium millet mimolette minced mincemeat mineral
minerals mini mint mints minute mirabelle mirepoix mirin miso mitre mix mixed
mixes mixture mixtures mizuame mizuna mocha modena modified modrulj moisture
molasses mold mollusc molluscs mollusk mollusks molybdate molybdenum momordic
monk monkfish mono monoammonium monobasic monocalcium monodiglyceride
monodiglycerides monodon monoglyceride monoglycerides monohydrate monolaurate
monomagnesium mononitrate mononucleotide monooleate monoolein monopalmitate
monopalmitin monophosphate monopotassic monopotassium monosaccharide
monosodium monostarch monostearate monostearin montan montanic montbeliard
montbrison monterey moong moose morbier morel morels moret morhua morning
mortadella morteaux mortierella moschata moss moth mothbean mother mountain
mourvèdre mozambique mozzarella msg msm muenster mueslis mugwort mukimame
mulberries mulberry mulkhiyah mullet multi multiple multipurpose mung mungbean
munich munster murillo muscadelle muscadet muscadine muscat muscovado mushroom
mushrooms muskrat musky mussel mussels must mustard mutton mycoprotein
myristic myrtifolia myrtle mytilus müesli mắm naan nachos nacmc nads nameko
nance nano napa naphthol naranjilla nashi natal natamycin native natural
naturally nature navel navy neapolitan neck nectaire nectar nectarine needle
nelumbo nemipteridae nemipterus neohesperidine neotame nephrops nescafe nettle
neufchâtel neutral new nhdc niacin niacinamide nib nibbed nibs nicotinamide
nicotinate nicotinic nielluccio nigella nile nisin nitrate nitrates nitrite
nitrites nitrogen nitrosyl nitrous nixtamalised nixtamalized nntural noble
noirmoutier non-fat nonfat nonpareil nonpareilles nonpareils noodle noodles
nopales norbixin nordic nori normalised normalized normandy north northern
norvegicus nougat nougats nozawana nuckwheat nucleic nucleotides number nuoc
nusslisalat nut nutmeg nutrient nutritional nuts nutweg oak oarfish oarweed
oat oatbran oatflakes oatflour oatmeal oats octafluorocyclobutane octenyl
octopus octyl oelek offal officinalis oganic oheloberries oil oiled oils
oilseed oilseeds oily oisan okara okra old oleic olein oleo oleoresin oleyl
oligoesters oligofructose oligosaccharide oligosaccharides olitorius olive
olives ome omega omelet omelette onagaimo onion onions only ononis oolong opo
orach orache orange oranges orcein oregano orellana orgeat oriental
originating orlean ornithine orthoboric orthophenyl orthophosphoric oscypek
ossau ostrich outdoor outside over oxide oxides oxidised oxtail oxygen oyster
oysters pacific padano pajarero pak pale palm palmaria palmata palmitate
palmitic palmityl palmoil palmolein panada panama pandalus paneer pangas
pangasius panko panthenol pantothenate pantothenic panulirus papaw papaya
paprika para paraben paracasei paraffin paraguayo parapenaeopsis paratapes
paratartaric paratha parboiled pardina parma parmesan parmigiano parsley
parsnip part partially partly partridge pasilla passata passion passionfruit
pasta pastas paste paster pasteurised pasteurized pastis pastry patagonian
patent patte patties patty paté pawpaw pdo pea peach peaches peanut peanuts
pear pearl pearled pearls pears peas pecan pecans peccorino pecorino pectate
pectin pectines pectins pedro pedrosillano peel peeled peeling peels
pelargonidin pelinkovac pellet pelleted penaeid penaeus pencillium penicillium
penne pentapotassium pentasodium peonidin pepeao pepeiao pepper peppercorn
peppercorns peppermint pepperoncini pepperoni peppers peptidase peptone perch
peri perilla permeate peroxide peroxyacetone perrenial persimmon persipan
persulfate peruvian peruvianum pesto petals petrolatum petroleum petunidin pgi
pgpr pharaoh pharaonis phe pheasant phenol phenylalanate phenylalanine
phenylcarbinol phenylmethyl pholiota phosphate phosphated phosphates
phosphatide phosphatides phosphor phosphoric phosphorylated phyllo
phylloquinone physically phytic phytomenadione phytosterol pickle pickled
pickles picodon picolinate pidolate pie pieces piedmont pierogi pig pigeon
pigment pigments pigs pilchard pilchards pili pilinut pilsner pimaracin
pimento pimentoes pimentos pimpinella pine pineapple pinenuts pink pinot pinto
piquillo piri pistachio pistachios pisto pita pitanga pits pitta pitted pizza
plaice plain plant plantago plantain plantarum plants plasticizer plavac
plavina plavinac plavka plazma plenty plesiopenaeus pleurotus plum poached
poblano pod podded pods poha pointed pok pokeberry polished polishing pollack
pollard pollen pollock polydec polydextrose polydimethyl polydimethylsiloxane
polyethylene polyglycerol polyglycitol polymer polymetaphosphate
polynicotinate polyoxyethylene polyoxyl polyphosphate polyphosphates
polyricinoleate polysiloxane polysorbate polyvidone polyvinyl
polyvinylpolypyrrolidone polyvinylpyrrolidone pomace pomegranate pomelo
ponceau pont popcorn popping poppy poppyseed porcini porgies porgy pork port
porterhouse portobella portobello pot potash potassium potato potatoes potatos
potherb poulsard poultry pounded pout poutassou pouting povidone powder
powdered powders pošip praline prawn prawns pre prebiotics precision precooked
prefried pregelatinisation pregelatinized prepackaged prepacked preparation
preparedfalafel preservative preservatives preserve preserved pressed prevent
prevents prickly prime primula pro probiotic procambarus process processed
proline proof propane propanediol propanoate propanoic propellant propellent
propionate propionic propolis propyl propylene propylparaben protease
proteases protect protected proteic protein proteinase proteins provence
provides provitamin provolone prune prunes prunus prussiate psyllium
pteroylmonoglutamic pudding pudina puff puffed pullulan pulp pulse pulses
pummelo pumpkin pure puree pureed purees purified purple purslane puréed pval
pvoh pvp pyridoxamine pyridoxine pyrophosphate pyrosulfite pyrosulphite quail
quality quark quatre queen quenelle quenelles quillai quillaia quillay quince
quinces quinine quinoa quinoline quorn raab rabbit rabe racemic rack raclette
radicchio radish radishes ragi rainbow raiponce raised raisin raising raisins
rajma rajmah rakia rambutan ramsons range rape rapeseed rapini rapunzel
raspberries raspberry rava ravioli raw rbst reared rebaudiana rebaudioside
reconstituted recovered rectified red redcurrant redfish reduced refined
refiners regato reggiano regular regulator regulators rehydrated reindeer
release relish remilled remoulade removed rennet resin restructured retention
reticulatus retinol retinyl reuteri rhamnosus rhizopus rhodiola rhodoxanthin
rhubarb rhubarbs rib riboflavin riboflavins ribonucleotide ribonucleotides
ribs ribwort rice riceflour rich ricotta riesling rind ring rings rinsed
risoni rivet rivolo rkatsiteli roach roast roasted robusta rocamadour rock
rocket rockfish roe roll rolled rolls romaine roman romanesco romanesque
romano rooibos root roquefort roqueforti roquette rosadas roscoff rosea
rosehip rosehips roselle rosemary rosewater rosin rosé roti roucou rough round
roundnose rowal rowan rowanberries rowanberry royal rubbed rubiginosa rubine
rubinpigment rubixanthin rubus ruby rucoli rugula rukatac rum rump runner rusk
russell russet rutabaga rutilus rye sablefish sablé sablés saccharate
saccharin saccharina saddle safed safflower saffron sage sago sainte saithe
sake salad salami salamino salar salema salers salicornia salies salmiac salmo
salmon salsify salt salted salts saltwater samai sambal samosa samphire san
sandalwood sandwich sanguifluus sapodilla saponaria sapote sapp sardine
sardines sasa satan satsuma saturn sauce sauces sauerkraut sausage sausages
sauteed sauternes savoie savory savoy saxifraga saxifrage sayer scaber scad
scalding scallions scallop scallops scampi scarlet scent schezwan schrimp
sciacarello scorpion scorpionfish scotch scottish sculptilis scup scuppaug sea
seabass seabream seabreams seafood seakale sealing seam seasalt seasoned
seasoning seaweed second secondary seed seeded seedless seedlings seeds
segment segments seitan select selected selenate selenite selenium semi
semisweet semiya semolina sencha separated sepia sepiella sequestrant serine
serrano serum sesame sesbania sesquicarbonate seville seviyan shallot shallots
shallow shank sharon shea sheanut sheathed sheep sheeps sheepshead sheet
sheets shell shellac shelled shellfish shells sherry shiitake shiro shiso
shoeblackplant shoot shoots shorea short shortbread shortcrust shortening
shortfin shoulder shoulders shred shredded shrimp shrimps siberian sichuan
sieved sifted silica silicate silicates silicoaluminate silicon silicone
siloxane silver silverskin silverskins simplicifolia sinensis single sio
sitnah skewer skim skimmed skin skinned skip skipjack sky skyr slaked sliced
slices slim slippery sloe small smith smoke smoked smoky snail snap snapper
snout snow soaked soapbark soapwort soba sockeye soda sodium sodiumglycinate
sofrito soft softened solar solid solids solution solvant somnifera sooji
sorbate sorbic sorbitan sorbitol sorghum sorrel soup sour sourdough soured
soursop south soy soya soyabean soyabeans soybean soybeans spaghetti spare
sparkling spearmint spears special species speckled speculaas speculoos
spelled spelt speltflour spermaceti spice spiced spices spicy spinach spined
spineless spinosa spiny spiramycin spirit spirulina splendor split sponge
spoon spores spot spotted sprat spray spread sprig spring sprout sproute
sprouted sprouts squash squeezed squid squirrel squirt ssp stabiliser
stabilisers stabilize stabilizer stabilizers stabilizing stale stalk stalks
standardised standardized stannous stanol star starch starches starchy
starlight starter starters steak steamed stearate stearic stearin stearins
stearoyl stearyl steel steers stem stemmed sterculia sterilised sterilized
stern sterol sterols stevia steviol stew stewed stick sticking sticky stilton
stinging stir stock stocks stomach stout strained straw strawberries
strawberry strengthening streptococcus streptomyces strip striped strips
strong stuffed stuffing style stylifera suavissimus subsp substance substitute
subtilis succinamic succinate succinates succinic succinicum succinique
succinylated succistearin sucralose sucroglyceride sucroglycerides sucrose
suet sugar sugarcane sugared sugars sugary suillus suisse suji sukkary
sulfanylpropanoic sulfate sulfates sulfites sulfone sulfur sulfuric sulphan
sulphate sulphates sulphite sulphites sulphur sulphuric sultana sultanas sumac
summer sun sundried sunflower sungold sunset superglycerinated superior
superolein surf surface surimi surinam surmullet susac sushi susina suspension
sustainable swamp sweat swede swedish sweet sweetbread sweetbriar sweetcorn
sweetened sweetener sweeteners sweetening sweetmint sweetsop swine swiss
swordfish swordtip sylvaner sylvine symbiotic synergist synonyms synthetic
syrah syrup syrups szechuan sémillon sépia tabasco table tagatose tagete
taggiasca tagliatelle tahini tahitian talc talcum taleggio tall tallow tamago
tamari tamarillo tamarind tangerine tangerines tangle tannier tannin tap
tapioca taproot taro tarragon tart tartaric tartness tartrate tartrates
tartrazine taste taurine tbhq tea teas teaseed teff tegument tempeh
tempranillo tencha tender tenderloin tenkasu tequila teran teriyaki terpene
tertiary tetraborate tetrahydroxybutane tetramine tetrapotassium tetrasodium
tetrasodiumpyrophosphate tetraterpenoids teuthida textured texturised
texturizing thaumatin theragra thermalised thermalized thermally thermised
thermized thermophilus thiabendazole thiamin thiamine thick thickened
thickener thickeners thickening thickness thigh thin thiodipropionic
thiosulfate thistle thompson thongweed thread threadfin threaric threonine
thyme tiger tigernut tilapia tilefish tilsit tin tips titanium toast toasted
tocopherol tocopherols tocopheryl toffee tofu tofus tomatillo tomatillos
tomato tomatoes tomatoseed tomme tongue tonguesole tonic toor tooth toothm top
topping tops tortilla torula totally touraine towelgourd tpgs traditional
tragacanth trans transglutaminase treacle treated treatment tree treenuts
trehalose tremella tri triacetate triacetin triacetone triacetoxypropane
triammonium tribasic tricalcium tricalciumphosphate tricarboxylate triethyl
triglycerides trimagnesium trimmed trimmings trinicotinate trioleate tripe
triperoxide triphosphate triphosphates tripolyphosphate tripotassium
trisilicate trisodium trispora tristearate triticale tropical tropsch trotters
trout truffle tryptone tryptophan tspp tsunomata tub tuber tubers tulsi tuna
tunas turbinado turbot turmeric turnip turnips turtle tuscan tylosin type
tyrosine ucuhuba udder udon uht ultra unblanched unbleached unbromated
uncooked undulate undulatus unenriched unfiltered unflavoured unfrozen
unhardened unhydrogenated unpasteurised unpasteurized unpeeled unpickled
unprepared unrefined unroasted unsalted unshelled unshiu unsmoked unsweetened
untoasted untreated urad urd urea uroteuthis ursi ursinum uvic val valais
valencia valine vanaspati vanilla vanillin vannamei varagu variegated varietal
varieties vatana veal vegan vegetable vegetables vegetarian veitchii velcorin
velka velvet venison venus vera verbena verdot veris vermicelli vermouth verna
vervain very vesca vexillum vii viii vinaigrette vine vinegar vinespinach
vinifera vintage vinyl violaxanthin violet virgin virginia viscosity viscous
vital vitamin vitamins vitis vitriol višana vodka volatile volvic vranac
vugava vulgaris västerbotten wafer wafers waffle wagyu wakame walnut walnuts
wasabi wash washed washing water watercress watermelon wax waxmelon waxy
weeping weever welschriesling welsh wensleydale west wetting wheat wheatflakes
wheatflour wheatgerm whey whipped whipping whiptail whiskey whiskeys whisky
white whitecurrant whitecurrants whiteleg whites whiting whole wholegrain
wholemeal wholewheat whortleberries whortleberry wild wildflower williams wine
wing winged wings winter withania without wolffish wombok wood woodland
woodruff woodtuft wool worcester worcestershire wormwood wort wrap wraps
xanthan xanthophyll xanthophylls ximenez xry xylanase xylitol xylo xylose
yacón yam yamabushitake yamaimo yambean yardlong yarrowia yautia yeast yellow
yellowfin yellowstripe yerba yoghourt yoghurt yogurt yolk yolks yomogi young
youngberries youngberry yuca yuzu zaatar zante zeaxanthin zespri zest zinc
zinfandel zuppa ōhelo ōheloberries žlahtina''');
