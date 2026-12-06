import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:leafeat_mobile/core/config/api_config.dart';
import 'package:leafeat_mobile/core/network/api_exception.dart';

class ApiClient {
  ApiClient({http.Client? httpClient, String? baseUrl})
    : _httpClient = httpClient ?? http.Client(),
      baseUrl = baseUrl ?? ApiConfig.baseUrl;

  final http.Client _httpClient;
  final String baseUrl;

  Future<dynamic> get(String path, {String? token}) async {
    final response = await _send(
      () => _httpClient.get(
        Uri.parse('$baseUrl$path'),
        headers: _headers(token: token),
      ),
    );
    return _decode(response);
  }

  Future<dynamic> post(String path, {Object? body, String? token}) async {
    final response = await _send(
      () => _httpClient.post(
        Uri.parse('$baseUrl$path'),
        headers: _headers(token: token),
        body: jsonEncode(body),
      ),
      isWrite: true,
    );
    return _decode(response);
  }

  Future<dynamic> put(String path, {Object? body, String? token}) async {
    final response = await _send(
      () => _httpClient.put(
        Uri.parse('$baseUrl$path'),
        headers: _headers(token: token),
        body: jsonEncode(body),
      ),
      isWrite: true,
    );
    return _decode(response);
  }

  Future<dynamic> delete(String path, {String? token}) async {
    final response = await _send(
      () => _httpClient.delete(
        Uri.parse('$baseUrl$path'),
        headers: _headers(token: token),
      ),
      isWrite: true,
    );
    return _decode(response);
  }

  Future<dynamic> postFile(
    String path, {
    required Uint8List bytes,
    required String fileName,
    String? token,
  }) async {
    try {
      final request = http.MultipartRequest('POST', Uri.parse('$baseUrl$path'));
      request.headers.addAll({
        'Accept': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      });
      request.files.add(
        http.MultipartFile.fromBytes('file', bytes, filename: fileName),
      );
      final streamed = await request.send().timeout(
        const Duration(seconds: 45),
      );
      return _decode(await http.Response.fromStream(streamed));
    } catch (error) {
      if (error is ApiException) rethrow;
      throw const ApiException(
        'Não foi possível enviar a foto. Verifique sua conexão e tente novamente.',
      );
    }
  }

  Map<String, String> _headers({String? token}) => {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
    if (token != null) 'Authorization': 'Bearer $token',
  };

  Future<http.Response> _send(Future<http.Response> Function() request, {bool isWrite = false}) async {
    try {
      return await request().timeout(const Duration(seconds: 12));
    } on TimeoutException {
      throw ApiException(isWrite
        ? 'O serviço demorou a responder. Confira se a alteração foi salva antes de tentar novamente.'
        : 'O serviço demorou a responder. Tente novamente em instantes.');
    } on http.ClientException {
      throw ApiException(isWrite
        ? 'A conexão foi interrompida. Confira se a alteração foi salva antes de tentar novamente.'
        : 'Não foi possível conectar. Verifique o Wi-Fi ou os dados móveis e tente novamente.');
    }
  }

  dynamic _decode(http.Response response) {
    dynamic data;
    if (response.body.isNotEmpty) {
      try {
        data = jsonDecode(utf8.decode(response.bodyBytes));
      } catch (_) {
        data = response.body;
      }
    }
    if (response.statusCode >= 200 && response.statusCode < 300) return data;

    var message = 'A operação não pôde ser concluída.';
    if (response.statusCode == 429) {
      message = 'Muitas solicitações. Aguarde alguns minutos antes de tentar novamente.';
    } else if (response.statusCode >= 500) {
      message = 'O serviço está temporariamente indisponível. Tente novamente em instantes.';
    } else if (data is Map<String, dynamic>) {
      message =
          data['message']?.toString() ?? _validationMessage(data) ?? message;
    }
    throw ApiException(message, statusCode: response.statusCode);
  }

  String? _validationMessage(Map<String, dynamic> data) {
    final errors = data['errors'];
    if (errors is! Map) return null;
    return errors.values
        .whereType<List>()
        .expand((messages) => messages)
        .map((message) => message.toString())
        .join('\n');
  }

  void close() => _httpClient.close();
}
