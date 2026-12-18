import 'dart:convert';
import 'package:http/http.dart' as http;

class TourApi {
  static const String serviceKey =
    String.fromEnvironment('TOUR_API_KEY');

  static const String baseUrl =
      'https://apis.data.go.kr/B551011/KorService2/areaBasedList2';

  static Future<List<Map<String, dynamic>>> fetchPlaces({
    String regionCode = '',
  }) async {
    final params = <String, String>{
      'serviceKey': serviceKey,
      'numOfRows': '30',
      'pageNo': '1',
      'MobileOS': 'WEB',
      'MobileApp': 'TravelZip',
      '_type': 'json',
      'arrange': 'Q',
      'contentTypeId': '12',
    };

    if (regionCode.isNotEmpty) {
      params['lDongRegnCd'] = regionCode;
    }

    final uri = Uri.parse(baseUrl).replace(
      queryParameters: params,
    );

    final response = await http.get(uri).timeout(
      const Duration(seconds: 20),
    );

    if (response.statusCode != 200) {
      throw Exception(
        'API 호출 실패: ${response.statusCode}',
      );
    }

    final data = jsonDecode(
      utf8.decode(response.bodyBytes),
    );

    final header = data['response']['header'];

    if (header['resultCode'].toString() != '0000') {
      throw Exception(
        header['resultMsg'] ?? 'API 응답 오류',
      );
    }

    final items = data['response']['body']['items'];

    if (items == null || items == '') {
      return [];
    }

    final item = items['item'];

    if (item is List) {
      return item
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }

    if (item is Map) {
      return [Map<String, dynamic>.from(item)];
    }

    return [];
  }
}