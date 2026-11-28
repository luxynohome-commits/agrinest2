import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

/// Mobile client for the independent climate API. No local scientific simulation.
class ClimateClient {
  ClimateClient(this.origin) {
    if (origin.scheme != 'https' || origin.host.isEmpty ||
        origin.userInfo.isNotEmpty || origin.hasQuery || origin.hasFragment) {
      throw ArgumentError('An HTTPS service origin is required');
    }
  }
  final Uri origin;
  static const deadline = Duration(seconds: 30);
  Future<Map<String, dynamic>> _request(String method, String path,
      {Map<String, dynamic>? data, Map<String, String>? query}) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
    try {
      return await (() async {
        final req = await client.openUrl(method,
            origin.replace(path: path, queryParameters: query));
        req.followRedirects = false;
        req.headers.set(HttpHeaders.acceptHeader, 'application/json');
        if (data != null) {
          req.headers.contentType = ContentType.json;
          req.write(jsonEncode(data));
        }
        final res = await req.close();
        if (res.statusCode != 200) {
          // Do not expose response bodies containing potentially private farm data.
          throw ClimateApiException(res.statusCode);
        }
        final buffer = BytesBuilder(copy: false);
        await for (final chunk in res) {
          buffer.add(chunk);
          if (buffer.length > 4 * 1024 * 1024) {
            throw const FormatException('Response exceeds size limit');
          }
        }
        final decoded = jsonDecode(utf8.decode(buffer.takeBytes()));
        if (decoded is! Map<String, dynamic>) {
          throw const FormatException('Unexpected response');
        }
        return decoded;
      })().timeout(deadline);
    } finally {
      client.close(force: true);
    }
  }

  Future<void> checkService() async {
    final health = await _request('GET', '/v1/health');
    if (health['service'] != 'climate' || health['status'] != 'service_running') {
      throw const FormatException('Independent climate service not found');
    }
  }

  Future<Map<String, dynamic>> analyze(Map<String, dynamic> reading,
      {required bool save}) async {
    await checkService();
    final result = await _request('POST',
        save ? '/api/v1/climate/manual-readings' : '/api/v1/climate/manual-reading',
        data: reading);
    if (result['source'] != 'manual_entry' || result['physics'] is! Map ||
        result['decision_support'] is! Map || result['stored'] != save) {
      throw const FormatException('Unexpected climate response');
    }
    return result;
  }

  Future<Map<String, dynamic>> history({
    required String zone, String? station, required String start, required String end,
  }) async {
    await checkService();
    final data = await _request('GET', '/api/v1/climate/manual-readings', query: {
      'zone_id': zone, if (station != null) 'station_id': station,
      'start': start, 'end': end, 'limit': '100',
    });
    if (data['source'] != 'manual_entry' || data['readings'] is! List) {
      throw const FormatException('Unexpected journal response');
    }
    return data;
  }
}

class ClimateApiException implements Exception {
  const ClimateApiException(this.status);
  final int status;
  String get message => switch (status) {
    401 || 403 => 'دسترسی به سرویس مجاز نیست.',
    404 => 'مسیر API اقلیم در این سرور موجود نیست.',
    409 => 'قرائت دیگری در این زمان ثبت شده؛ بازنویسی مجاز نیست.',
    422 => 'داده‌ها یا بازه زمانی معتبر نیستند.',
    503 => 'سرویس یا پایگاه داده اقلیم آماده نیست.',
    _ => 'خطای سرویس اقلیم (HTTP $status).',
  };
}
