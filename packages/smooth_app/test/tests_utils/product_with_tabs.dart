import 'package:openfoodfacts/openfoodfacts.dart';

/// The tabs of [productWithTabs], in the order the server gives them.
const List<String> tabIds = <String>[
  'health_card_simplified',
  'environment_card_simplified',
  'packaging_card',
];

/// A product whose page has three tabs. In Halal Pal all tabs come from the
/// server: the original app's "For me", Prices and Folksonomy tabs are gone.
Product productWithTabs() =>
    Product(barcode: '0000000000000')
      ..knowledgePanels = KnowledgePanels(
        panelIdToPanelMap: <String, KnowledgePanel>{
          'simplified_root': KnowledgePanel(
            titleElement: const TitleElement(title: 'root'),
            elements: <KnowledgePanelElement>[
              for (final String id in tabIds)
                KnowledgePanelElement(
                  elementType: KnowledgePanelElementType.PANEL,
                  panelElement: KnowledgePanelPanelIdElement(panelId: id),
                ),
            ],
          ),
          for (final String id in tabIds)
            id: KnowledgePanel(
              titleElement: TitleElement(title: id),
              elements: const <KnowledgePanelElement>[],
            ),
        },
      );
