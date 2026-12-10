import 'package:material_ui/material_ui.dart';

import '../models/ai_provider_config.dart';
import '../models/ai_task_models.dart';
import '../services/hf_ai_client.dart';
import '../widgets/provider_status_banner.dart';
import '../widgets/result_card.dart';

/// Summarization screen with format presets (brief, bullet points, detailed) and compression stats.
class SummarizeScreen extends StatefulWidget {
  const SummarizeScreen({
    super.key,
    required this.config,
    required this.client,
    required this.onOpenSettings,
    required this.onHistoryAdded,
  });

  final AiProviderConfig config;
  final HfAiClient client;
  final VoidCallback onOpenSettings;
  final ValueChanged<HistoryEntry> onHistoryAdded;

  @override
  State<SummarizeScreen> createState() => _SummarizeScreenState();
}

class _SummarizeScreenState extends State<SummarizeScreen> {
  final TextEditingController _textController = TextEditingController();
  SummaryFormat _format = SummaryFormat.bullets;
  bool _isLoading = false;
  AiResult? _result;
  int _lastInputChars = 0;
  String? _error;

  static const String _sampleArticle =
      'Hugging Face se ha consolidado como el ecosistema abierto líder para '
      'modelos de inteligencia artificial, reuniendo cientos de miles de modelos '
      'de procesamiento de lenguaje natural, visión por computadora y audio. '
      'Gracias a los Spaces gratuitos basados en Gradio, cualquier desarrollador '
      'puede publicar su propio backend de traducción, resumen o generación de '
      'texto y consumirlo mediante HTTP estándar desde aplicaciones Flutter en '
      'Android, iOS y Web. Además, al usar protocolos compatibles con OpenAI, '
      'las aplicaciones pueden alternar fácilmente entre modelos abiertos alojados '
      'en la nube o ejecutados de manera local en el equipo del usuario sin '
      'cambiar la interfaz ni la lógica principal.';

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  Future<void> _summarize() async {
    if (_isLoading) return;
    final input = _textController.text.trim();
    setState(() {
      _isLoading = true;
      _error = null;
      _lastInputChars = input.length;
    });

    try {
      final res = await widget.client.summarize(
        text: input,
        format: _format,
        config: widget.config,
      );
      if (!mounted) return;
      setState(() {
        _result = res;
        _isLoading = false;
      });
      widget.onHistoryAdded(
        HistoryEntry(
          taskType: 'summarize',
          inputPreview: input.length > 90 ? '${input.substring(0, 90)}…' : input,
          outputText: res.text,
          modelUsed: res.modelUsed,
          createdAt: res.createdAt,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _isLoading = false;
      });
    }
  }

  String? get _compressionLabel {
    if (_result == null || _lastInputChars <= 0) return null;
    final outLen = _result!.text.length;
    final pct = ((1 - (outLen / _lastInputChars)) * 100).round();
    if (pct <= 0) return '$outLen caracteres';
    return '-$pct% de longitud';
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Resumen de Textos')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              ProviderStatusBanner(
                config: widget.config,
                onTapConfigure: widget.onOpenSettings,
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: SummaryFormat.values.map((fmt) {
                  return ChoiceChip(
                    label: Text(fmt.label),
                    selected: fmt == _format,
                    onSelected: (_) => setState(() => _format = fmt),
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _textController,
                minLines: 6,
                maxLines: 12,
                decoration: InputDecoration(
                  hintText: 'Pega aquí un artículo, correo o documento largo...',
                  filled: true,
                  fillColor: scheme.surfaceContainerHigh,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerLeft,
                child: ActionChip(
                  avatar: const Icon(Icons.article_outlined, size: 16),
                  label: const Text('Cargar texto de ejemplo'),
                  onPressed: () {
                    setState(() {
                      _textController.text = _sampleArticle;
                    });
                  },
                ),
              ),
              const SizedBox(height: 14),
              FilledButton.icon(
                onPressed: _isLoading ? null : _summarize,
                icon: _isLoading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.summarize_outlined),
                label: Text(_isLoading ? 'Resumiendo...' : 'Resumir texto'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 14),
                Card(
                  color: scheme.errorContainer.withValues(alpha: 0.4),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _error!,
                          style: TextStyle(color: scheme.onErrorContainer),
                        ),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton.icon(
                            onPressed: widget.onOpenSettings,
                            icon: const Icon(Icons.settings_outlined, size: 16),
                            label: const Text('Revisar Ajustes'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              if (_result != null) ...[
                const SizedBox(height: 16),
                ResultCard(
                  title: 'Resumen (${_format.label})',
                  result: _result!,
                  extraBadge: _compressionLabel,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
