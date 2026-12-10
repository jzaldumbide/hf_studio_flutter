enum SupportedLanguage {
  es('es', 'Español', 'Spanish'),
  en('en', 'Inglés', 'English'),
  fr('fr', 'Francés', 'French'),
  de('de', 'Alemán', 'German'),
  pt('pt', 'Portugués', 'Portuguese'),
  it('it', 'Italiano', 'Italian'),
  ja('ja', 'Japonés', 'Japanese'),
  zh('zh', 'Chino', 'Chinese');

  const SupportedLanguage(this.code, this.labelEs, this.englishName);

  final String code;
  final String labelEs;
  final String englishName;
}

enum GenerationStyle {
  balanced('Equilibrado', 'Responde de forma clara, natural y bien estructurada en español.'),
  professional('Profesional', 'Usa un tono profesional, conciso y ejecutivo en español.'),
  creative('Creativo', 'Usa un estilo creativo, expresivo e imaginativo en español.'),
  simple('Explicación simple', 'Explica con lenguaje sencillo, analogías claras y ejemplos cotidianos en español.'),
  technical('Código / Técnico', 'Responde con precisión técnica y ejemplos de código claros cuando aplique.'),
  marketing('Marketing', 'Redacta un texto persuasivo, atractivo y orientado a la acción en español.');

  const GenerationStyle(this.label, this.systemInstruction);

  final String label;
  final String systemInstruction;
}

enum SummaryFormat {
  short('Breve', 'Resume el texto en un solo párrafo claro de 2 a 4 frases.'),
  bullets('Puntos clave', 'Resume el texto en una lista de 4 a 6 viñetas concisas con las ideas principales.'),
  detailed('Detallado', 'Genera un resumen ejecutivo estructurado con idea principal, puntos clave y conclusión.');

  const SummaryFormat(this.label, this.instruction);

  final String label;
  final String instruction;
}

class AiResult {
  const AiResult({
    required this.text,
    required this.modelUsed,
    required this.providerLabel,
    required this.latencyMs,
    required this.createdAt,
  });

  final String text;
  final String modelUsed;
  final String providerLabel;
  final int latencyMs;
  final DateTime createdAt;

  String get formattedLatency {
    if (latencyMs < 1000) return '$latencyMs ms';
    return '${(latencyMs / 1000).toStringAsFixed(2)} s';
  }
}

class HistoryEntry {
  const HistoryEntry({
    required this.taskType,
    required this.inputPreview,
    required this.outputText,
    required this.modelUsed,
    required this.createdAt,
  });

  final String taskType; // translate | generate | summarize
  final String inputPreview;
  final String outputText;
  final String modelUsed;
  final DateTime createdAt;

  Map<String, dynamic> toJson() => {
    'taskType': taskType,
    'inputPreview': inputPreview,
    'outputText': outputText,
    'modelUsed': modelUsed,
    'createdAt': createdAt.toIso8601String(),
  };

  factory HistoryEntry.fromJson(Map<String, dynamic> json) {
    return HistoryEntry(
      taskType: (json['taskType'] as String?) ?? 'generate',
      inputPreview: (json['inputPreview'] as String?) ?? '',
      outputText: (json['outputText'] as String?) ?? '',
      modelUsed: (json['modelUsed'] as String?) ?? '',
      createdAt:
          DateTime.tryParse((json['createdAt'] as String?) ?? '') ??
          DateTime.now(),
    );
  }
}
