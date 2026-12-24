import 'package:flutter_test/flutter_test.dart';
import 'package:openfoodfacts/openfoodfacts.dart';
import 'package:smooth_app/data_models/fetched_product.dart';

void main() {
  bool isValid(Product product) => FetchedProduct.found(product).isValid;

  const List<String> noPhotos = <String>['en:photos-to-be-uploaded'];

  test('a product with ingredients is shown even without a photo', () {
    expect(
      isValid(
        Product(barcode: '1', ingredientsText: 'pork')..statesTags = noPhotos,
      ),
      isTrue,
    );
    expect(
      isValid(
        Product(
          barcode: '1',
          ingredientsTextInLanguages: <OpenFoodFactsLanguage, String>{
            OpenFoodFactsLanguage.GERMAN: 'Schweinefleisch',
          },
        )..statesTags = noPhotos,
      ),
      isTrue,
    );
  });

  test('a product with only a name, or only a photo, is shown', () {
    expect(
      isValid(Product(barcode: '1', productName: 'Tea')..statesTags = noPhotos),
      isTrue,
    );
    expect(
      isValid(Product(barcode: '1')..statesTags = <String>['en:to-be-checked']),
      isTrue,
    );
  });

  test('an empty entry is treated like an unknown barcode', () {
    expect(isValid(Product(barcode: '1')..statesTags = noPhotos), isFalse);
    expect(
      isValid(Product(barcode: '1', ingredientsText: ' ', productName: '')),
      isFalse,
    );
    expect(const FetchedProduct.internetNotFound().isValid, isFalse);
  });
}
