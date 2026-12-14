import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;

Future<Map<String, dynamic>> fetchCurrentWeather({
  required double latitude,
  required double longitude,
  required String apiKey,
}) async {
  final uri = Uri.https(
    'api.openweathermap.org',
    '/data/2.5/weather',
    {
      'lat': latitude.toString(),
      'lon': longitude.toString(),
      'appid': apiKey,
      'units': 'metric',
    },
  );
  final response = await http.get(uri).timeout(const Duration(seconds: 10));
  if (response.statusCode != 200) {
    throw HttpException('Weather request returned ${response.statusCode}');
  }
  final decoded = jsonDecode(response.body);
  if (decoded is! Map<String, dynamic>) {
    throw const FormatException('Weather response must be a JSON object');
  }
  return decoded;
}

