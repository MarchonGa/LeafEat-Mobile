import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:leafeat_mobile/core/network/api_client.dart';
import 'package:leafeat_mobile/features/establishments/data/establishments_repository.dart';

void main() {
  test('photo filter is optional and combines with dietary filters', () async {
    final requests = <Uri>[];
    final client = ApiClient(baseUrl: 'https://example.test', httpClient: MockClient((request) async {
      requests.add(request.url);
      return http.Response('[]', 200);
    }));
    addTearDown(client.close);
    final repository = EstablishmentsRepository(client);
    await repository.searchDishes(calories: 400);
    await repository.searchDishes(calories: 400, withPhoto: true, vegan: true, dietaryRestrictions: ['peanut']);
    expect(requests.first.queryParameters.containsKey('withPhoto'), isFalse);
    expect(requests.last.queryParameters, {'calories': '400', 'withPhoto': 'true', 'vegan': 'true', 'dietaryRestrictions': 'peanut'});
  });
}
