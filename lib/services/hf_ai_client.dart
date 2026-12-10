import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/ai_provider_config.dart';
import '../models/ai_task_models.dart';

class AiClientException implements Exception {
  const AiClientException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

/// Unified AI inference client supporting:
/// 1) Free Hugging Face Spaces via Gradio REST SSE (`/gradio_api/call/<fn>`).
/// 2) Official Hugging Face Inference Router (`router.huggingface.co/v1/chat/completions`).
/// 3) Free OpenAI-compatible providers (Groq, OpenRouter `:free`, LM Studio, Ollama).
class HfAiClient {
  HfAiClient({http.Client? httpClient})
    : _http = httpClient ?? http.Client();

  final http.Client _http;

  Future<AiResult> translate({
    required String text,
    required SupportedLanguage source,
    required SupportedLanguage target,
    required AiProviderConfig config,
  }) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) {
      throw const AiClientException('Escribe el texto que deseas traducir.');
    }

    final sw = Stopwatch()..start();

    final String output;
    if (config.type == AiProviderType.hfSpace) {
      output = await _callGradioSpace(
        config: config,
        endpoint: config.spaceTranslateEndpoint,
        data: [trimmed, source.code, target.code],
      );
    } else {
      output = await _callChatCompletions(
        config: config,
        systemPrompt:
            'You are a precise professional translator. Translate the user text '
            'from ${source.englishName} to ${target.englishName}. Return ONLY the '
            'translated text without explanations or quotes.',
        userPrompt: trimmed,
        temperature: 0.2,
        maxTokens: 1024,
      );
    }

    sw.stop();
    return AiResult(
      text: output.trim(),
      modelUsed: config.model,
      providerLabel: config.presetName,
      latencyMs: sw.elapsedMilliseconds,
      createdAt: DateTime.now(),
    );
  }

  Future<AiResult> generate({
    required String prompt,
    required GenerationStyle style,
    required double temperature,
    required AiProviderConfig config,
  }) async {
    final trimmed = prompt.trim();
    if (trimmed.isEmpty) {
      throw const AiClientException('Escribe un prompt para generar texto.');
    }

    final sw = Stopwatch()..start();

    final String output;
    if (config.type == AiProviderType.hfSpace) {
      output = await _callGradioSpace(
        config: config,
        endpoint: config.spaceGenerateEndpoint,
        data: [trimmed, style.label, temperature],
      );
    } else {
      output = await _callChatCompletions(
        config: config,
        systemPrompt: style.systemInstruction,
        userPrompt: trimmed,
        temperature: temperature,
        maxTokens: 1024,
      );
    }

    sw.stop();
    return AiResult(
      text: output.trim(),
      modelUsed: config.model,
      providerLabel: config.presetName,
      latencyMs: sw.elapsedMilliseconds,
      createdAt: DateTime.now(),
    );
  }

  Future<AiResult> summarize({
    required String text,
    required SummaryFormat format,
    required AiProviderConfig config,
  }) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) {
      throw const AiClientException('Pega o escribe un texto para resumir.');
    }

    final sw = Stopwatch()..start();

    final String output;
    if (config.type == AiProviderType.hfSpace) {
      output = await _callGradioSpace(
        config: config,
        endpoint: config.spaceSummarizeEndpoint,
        data: [trimmed, format.label],
      );
    } else {
      output = await _callChatCompletions(
        config: config,
        systemPrompt:
            'Eres un asistente experto en síntesis de textos en español. '
            '${format.instruction} Responde únicamente con el resumen.',
        userPrompt: trimmed,
        temperature: 0.3,
        maxTokens: 700,
      );
    }

    sw.stop();
    return AiResult(
      text: output.trim(),
      modelUsed: config.model,
      providerLabel: config.presetName,
      latencyMs: sw.elapsedMilliseconds,
      createdAt: DateTime.now(),
    );
  }

  Future<String> testConnection(AiProviderConfig config) async {
    if (config.type == AiProviderType.hfSpace) {
      final base = config.normalizedBaseUrl;
      if (base.isEmpty || base.contains('tu-usuario')) {
        throw const AiClientException(
          'Configura primero la URL real de tu Hugging Face Space (ej. https://usuario-hf-studio.hf.space).',
        );
      }
      final uri = Uri.parse('$base/gradio_api/info');
      final response = await _http
          .get(uri, headers: _authHeaders(config))
          .timeout(const Duration(seconds: 20));
      if (response.statusCode >= 200 && response.statusCode < 300) {
        return 'Conexión exitosa con el Space Gradio en $base';
      }
      throw AiClientException(
        'El Space respondió con HTTP ${response.statusCode}. Verifica que esté activo (Running).',
        statusCode: response.statusCode,
      );
    }

    final reply = await _callChatCompletions(
      config: config,
      systemPrompt: 'Reply with OK only.',
      userPrompt: 'Ping',
      temperature: 0.0,
      maxTokens: 12,
    );
    return 'Conexión exitosa (${config.model}): ${reply.trim()}';
  }

  Future<String> _callGradioSpace({
    required AiProviderConfig config,
    required String endpoint,
    required List<Object?> data,
  }) async {
    final base = config.normalizedBaseUrl;
    if (base.isEmpty || base.contains('tu-usuario')) {
      throw const AiClientException(
        'Configura la URL de tu Hugging Face Space gratuito en Ajustes (o cambia a Groq / OpenRouter / LM Studio).',
      );
    }

    final cleanEp = endpoint.trim().replaceAll(RegExp(r'^/+'), '');
    var callPrefix = '$base/gradio_api/call/$cleanEp';
    final headers = <String, String>{
      'Content-Type': 'application/json',
      ..._authHeaders(config),
    };

    var postRes = await _http
        .post(
          Uri.parse(callPrefix),
          headers: headers,
          body: jsonEncode({'data': data}),
        )
        .timeout(const Duration(seconds: 30));

    // Fallback for older Gradio 4 Spaces using `/call/<endpoint>`
    if (postRes.statusCode == 404) {
      callPrefix = '$base/call/$cleanEp';
      postRes = await _http
          .post(
            Uri.parse(callPrefix),
            headers: headers,
            body: jsonEncode({'data': data}),
          )
          .timeout(const Duration(seconds: 30));
    }

    if (postRes.statusCode < 200 || postRes.statusCode >= 300) {
      throw _mapHttpError(postRes.statusCode, postRes.body, config);
    }

    final postBody = jsonDecode(postRes.body);
    final eventId = postBody is Map<String, dynamic>
        ? postBody['event_id'] as String?
        : null;
    if (eventId == null || eventId.isEmpty) {
      throw const AiClientException(
        'El Hugging Face Space no devolvió un event_id válido.',
      );
    }

    final sseRes = await _http
        .get(Uri.parse('$callPrefix/$eventId'), headers: _authHeaders(config))
        .timeout(const Duration(seconds: 90));

    if (sseRes.statusCode < 200 || sseRes.statusCode >= 300) {
      throw _mapHttpError(sseRes.statusCode, sseRes.body, config);
    }

    return parseGradioSseOutput(sseRes.body);
  }

  /// Parses a Gradio SSE response body (`event: complete` + `data: [...]`).
  static String parseGradioSseOutput(String sseBody) {
    final lines = const LineSplitter().convert(sseBody);
    String? currentEvent;
    String? lastError;

    for (final rawLine in lines) {
      final line = rawLine.trim();
      if (line.isEmpty) continue;
      if (line.startsWith('event:')) {
        currentEvent = line.substring(6).trim();
        continue;
      }
      if (line.startsWith('data:')) {
        final payload = line.substring(5).trim();
        if (currentEvent == 'error') {
          lastError = payload.isEmpty ? 'Error en el Space Gradio.' : payload;
          continue;
        }
        if (currentEvent == 'complete') {
          final decoded = jsonDecode(payload);
          if (decoded is List && decoded.isNotEmpty) {
            final first = decoded.first;
            if (first is String) return first;
            return jsonEncode(first);
          }
          if (decoded is String) return decoded;
        }
      }
    }

    if (lastError != null) {
      throw AiClientException('Error en Hugging Face Space: $lastError');
    }
    throw const AiClientException(
      'No se recibió un evento "complete" desde el Space de Hugging Face.',
    );
  }

  Future<String> _callChatCompletions({
    required AiProviderConfig config,
    required String systemPrompt,
    required String userPrompt,
    required double temperature,
    required int maxTokens,
  }) async {
    if (!config.isLocalhost && config.apiKey.trim().isEmpty) {
      throw AiClientException(
        'Falta la API Key / Token para ${config.presetName}. Configúrala en la pestaña Ajustes.',
      );
    }

    final uri = Uri.parse(config.chatCompletionsUrl);
    final headers = <String, String>{
      'Content-Type': 'application/json',
      ..._authHeaders(config),
    };

    final body = jsonEncode({
      'model': config.model.trim(),
      'messages': [
        {'role': 'system', 'content': systemPrompt},
        {'role': 'user', 'content': userPrompt},
      ],
      'temperature': temperature,
      'max_tokens': maxTokens,
    });

    final response = await _http
        .post(uri, headers: headers, body: body)
        .timeout(const Duration(seconds: 60));

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw _mapHttpError(response.statusCode, response.body, config);
    }

    final parsed = jsonDecode(utf8.decode(response.bodyBytes));
    if (parsed is Map<String, dynamic>) {
      final choices = parsed['choices'];
      if (choices is List && choices.isNotEmpty) {
        final first = choices.first;
        if (first is Map<String, dynamic>) {
          final message = first['message'];
          if (message is Map<String, dynamic> && message['content'] is String) {
            return message['content'] as String;
          }
          if (first['text'] is String) {
            return first['text'] as String;
          }
        }
      }
    }

    throw const AiClientException(
      'La respuesta del proveedor no contiene contenido de texto válido.',
    );
  }

  Map<String, String> _authHeaders(AiProviderConfig config) {
    final token = config.apiKey.trim();
    if (token.isEmpty) return const {};
    return {'Authorization': 'Bearer $token'};
  }

  AiClientException _mapHttpError(
    int statusCode,
    String responseBody,
    AiProviderConfig config,
  ) {
    if (statusCode == 401 || statusCode == 403) {
      return AiClientException(
        'Token o API Key inválido (HTTP $statusCode). Verifica tus credenciales en Ajustes.',
        statusCode: statusCode,
      );
    }
    if (statusCode == 402) {
      return const AiClientException(
        'Hugging Face Router requiere plan PRO o créditos prepago (HTTP 402). '
        'Para usarlo gratis, cambia en Ajustes a "HF Space Propio (Gratis)", "Groq Free Tier", "OpenRouter (:free)" o "LM Studio Local".',
        statusCode: 402,
      );
    }
    if (statusCode == 429) {
      return const AiClientException(
        'Límite temporal de peticiones alcanzado (HTTP 429). Espera unos segundos e intenta de nuevo.',
        statusCode: 429,
      );
    }
    if (statusCode == 503) {
      return const AiClientException(
        'El modelo se está iniciando en frío (HTTP 503). Intenta de nuevo en unos segundos.',
        statusCode: 503,
      );
    }

    String detail = responseBody;
    try {
      final decoded = jsonDecode(responseBody);
      if (decoded is Map<String, dynamic>) {
        final err = decoded['error'];
        if (err is Map<String, dynamic> && err['message'] is String) {
          detail = err['message'] as String;
        } else if (err is String) {
          detail = err;
        }
      }
    } catch (_) {}

    final shortDetail =
        detail.length > 180 ? '${detail.substring(0, 180)}...' : detail;
    return AiClientException(
      'Error HTTP $statusCode en ${config.presetName}: $shortDetail',
      statusCode: statusCode,
    );
  }
}
