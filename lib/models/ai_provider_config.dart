import 'dart:convert';

enum AiProviderType {
  hfSpace(
    id: 'hf_space',
    label: 'HF Space (Gradio Gratis)',
    shortLabel: 'HF Space',
    description:
        'Consume un Space público o propio de Hugging Face vía Gradio REST API sin créditos.',
  ),
  openAiCompatible(
    id: 'openai_compat',
    label: 'API OpenAI-Compatible (Gratis / Local)',
    shortLabel: 'OpenAI-Compat',
    description:
        'Compatible con Groq (free tier), OpenRouter (:free), LM Studio u Ollama local.',
  ),
  hfRouter(
    id: 'hf_router',
    label: 'HF Inference Router',
    shortLabel: 'HF Router',
    description:
        'Endpoint oficial router.huggingface.co/v1/chat/completions (requiere HF_TOKEN con PRO o créditos).',
  );

  const AiProviderType({
    required this.id,
    required this.label,
    required this.shortLabel,
    required this.description,
  });

  final String id;
  final String label;
  final String shortLabel;
  final String description;

  static AiProviderType fromId(String? id) {
    for (final value in AiProviderType.values) {
      if (value.id == id) return value;
    }
    return AiProviderType.hfSpace;
  }
}

class AiProviderConfig {
  const AiProviderConfig({
    required this.type,
    required this.presetName,
    required this.baseUrl,
    required this.model,
    this.apiKey = '',
    this.spaceTranslateEndpoint = 'translate',
    this.spaceGenerateEndpoint = 'generate',
    this.spaceSummarizeEndpoint = 'summarize',
  });

  final AiProviderType type;
  final String presetName;
  final String baseUrl;
  final String model;
  final String apiKey;
  final String spaceTranslateEndpoint;
  final String spaceGenerateEndpoint;
  final String spaceSummarizeEndpoint;

  String get normalizedBaseUrl => baseUrl.trim().replaceAll(RegExp(r'/+$'), '');

  bool get isLocalhost =>
      normalizedBaseUrl.contains('localhost') ||
      normalizedBaseUrl.contains('127.0.0.1');

  bool get isConfigured {
    if (normalizedBaseUrl.isEmpty) return false;
    switch (type) {
      case AiProviderType.hfSpace:
        return !normalizedBaseUrl.contains('tu-usuario');
      case AiProviderType.hfRouter:
        return apiKey.trim().isNotEmpty && model.trim().isNotEmpty;
      case AiProviderType.openAiCompatible:
        return model.trim().isNotEmpty &&
            (isLocalhost || apiKey.trim().isNotEmpty);
    }
  }

  String get chatCompletionsUrl {
    final clean = normalizedBaseUrl;
    if (clean.endsWith('/chat/completions')) return clean;
    if (clean.endsWith('/v1')) return '$clean/chat/completions';
    return '$clean/v1/chat/completions';
  }

  AiProviderConfig copyWith({
    AiProviderType? type,
    String? presetName,
    String? baseUrl,
    String? model,
    String? apiKey,
    String? spaceTranslateEndpoint,
    String? spaceGenerateEndpoint,
    String? spaceSummarizeEndpoint,
  }) {
    return AiProviderConfig(
      type: type ?? this.type,
      presetName: presetName ?? this.presetName,
      baseUrl: baseUrl ?? this.baseUrl,
      model: model ?? this.model,
      apiKey: apiKey ?? this.apiKey,
      spaceTranslateEndpoint:
          spaceTranslateEndpoint ?? this.spaceTranslateEndpoint,
      spaceGenerateEndpoint:
          spaceGenerateEndpoint ?? this.spaceGenerateEndpoint,
      spaceSummarizeEndpoint:
          spaceSummarizeEndpoint ?? this.spaceSummarizeEndpoint,
    );
  }

  Map<String, dynamic> toJson() => {
    'type': type.id,
    'presetName': presetName,
    'baseUrl': baseUrl,
    'model': model,
    'apiKey': apiKey,
    'spaceTranslateEndpoint': spaceTranslateEndpoint,
    'spaceGenerateEndpoint': spaceGenerateEndpoint,
    'spaceSummarizeEndpoint': spaceSummarizeEndpoint,
  };

  factory AiProviderConfig.fromJson(Map<String, dynamic> json) {
    return AiProviderConfig(
      type: AiProviderType.fromId(json['type'] as String?),
      presetName: (json['presetName'] as String?) ?? 'HF Space (Gratis)',
      baseUrl: (json['baseUrl'] as String?) ?? defaultConfig.baseUrl,
      model: (json['model'] as String?) ?? defaultConfig.model,
      apiKey: (json['apiKey'] as String?) ?? '',
      spaceTranslateEndpoint:
          (json['spaceTranslateEndpoint'] as String?) ?? 'translate',
      spaceGenerateEndpoint:
          (json['spaceGenerateEndpoint'] as String?) ?? 'generate',
      spaceSummarizeEndpoint:
          (json['spaceSummarizeEndpoint'] as String?) ?? 'summarize',
    );
  }

  String encodeJson() => jsonEncode(toJson());

  static AiProviderConfig? decodeJson(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    try {
      final map = jsonDecode(raw);
      if (map is Map<String, dynamic>) {
        return AiProviderConfig.fromJson(map);
      }
    } catch (_) {}
    return null;
  }

  static const AiProviderConfig defaultConfig = AiProviderConfig(
    type: AiProviderType.hfSpace,
    presetName: 'HF Space Propio (Gratis)',
    baseUrl: 'https://tu-usuario-hf-studio.hf.space',
    model: 'HF Space Gradio CPU',
  );

  static const List<AiProviderConfig> presets = [
    AiProviderConfig(
      type: AiProviderType.hfSpace,
      presetName: 'HF Space Propio (Gratis)',
      baseUrl: 'https://tu-usuario-hf-studio.hf.space',
      model: 'HF Space Gradio CPU',
    ),
    AiProviderConfig(
      type: AiProviderType.openAiCompatible,
      presetName: 'Groq Free Tier',
      baseUrl: 'https://api.groq.com/openai/v1',
      model: 'llama-3.3-70b-versatile',
    ),
    AiProviderConfig(
      type: AiProviderType.openAiCompatible,
      presetName: 'OpenRouter (:free)',
      baseUrl: 'https://openrouter.ai/api/v1',
      model: 'meta-llama/llama-3.3-70b-instruct:free',
    ),
    AiProviderConfig(
      type: AiProviderType.openAiCompatible,
      presetName: 'LM Studio Local (Gratis)',
      baseUrl: 'http://localhost:1234/v1',
      model: 'local-model',
    ),
    AiProviderConfig(
      type: AiProviderType.openAiCompatible,
      presetName: 'Ollama Local (Gratis)',
      baseUrl: 'http://localhost:11434/v1',
      model: 'qwen2.5:3b',
    ),
    AiProviderConfig(
      type: AiProviderType.hfRouter,
      presetName: 'HF Inference Router',
      baseUrl: 'https://router.huggingface.co/v1',
      model: 'Qwen/Qwen2.5-7B-Instruct',
    ),
  ];
}
