import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/hf_hub_model.dart';

/// Queries the public, 100% free Hugging Face Hub REST API (no token required)
/// to discover trending models for translation, summarization, and text generation.
class HfHubService {
  HfHubService({http.Client? httpClient})
    : _http = httpClient ?? http.Client();

  final http.Client _http;

  Future<List<HfHubModel>> searchModels({
    String query = '',
    String? pipelineTag,
    int limit = 15,
  }) async {
    final params = <String, String>{
      'sort': 'downloads',
      'direction': '-1',
      'limit': '$limit',
      if (query.trim().isNotEmpty) 'search': query.trim(),
      if (pipelineTag != null && pipelineTag.isNotEmpty) 'filter': pipelineTag,
    };

    final uri = Uri.https('huggingface.co', '/api/models', params);
    final response = await _http.get(uri).timeout(const Duration(seconds: 15));

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        'No se pudo consultar Hugging Face Hub (HTTP ${response.statusCode}).',
      );
    }

    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (decoded is! List) return const [];

    return decoded
        .whereType<Map<String, dynamic>>()
        .map(HfHubModel.fromJson)
        .where((m) => m.id.isNotEmpty)
        .toList();
  }
}
