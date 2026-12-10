import 'package:material_ui/material_ui.dart';

import '../models/ai_provider_config.dart';
import '../models/ai_task_models.dart';
import '../services/hf_ai_client.dart';
import '../widgets/provider_status_banner.dart';
import '../widgets/result_card.dart';

/// Multilingual translation screen powered by Hugging Face Spaces, HF Router, or free APIs.
class TranslateScreen extends StatefulWidget {
  const TranslateScreen({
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
  State<TranslateScreen> createState() => _TranslateScreenState();
}

class _TranslateScreenState extends State<TranslateScreen> {
  final TextEditingController _inputController = TextEditingController();
  SupportedLanguage _source = SupportedLanguage.es;
  SupportedLanguage _target = SupportedLanguage.en;
  bool _isLoading = false;
  AiResult? _result;
  String? _error;

  @override
  void dispose() {
    _inputController.dispose();
    super.dispose();
  }

  void _swapLanguages() {
    setState(() {
      final prevSource = _source;
      _source = _target;
      _target = prevSource;
      if (_result != null && _result!.text.isNotEmpty) {
        _inputController.text = _result!.text;
        _result = null;
      }
    });
  }

  Future<void> _translate() async {
    if (_isLoading) return;
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final res = await widget.client.translate(
        text: _inputController.text,
        source: _source,
        target: _target,
        config: widget.config,
      );
      if (!mounted) return;
      setState(() {
        _result = res;
        _isLoading = false;
      });
      widget.onHistoryAdded(
        HistoryEntry(
          taskType: 'translate',
          inputPreview:
              '[${_source.code.toUpperCase()}→${_target.code.toUpperCase()}] ${_inputController.text.trim()}',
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

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Traductor IA')),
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
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<SupportedLanguage>(
                      initialValue: _source,
                      decoration: const InputDecoration(
                        labelText: 'Origen',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      items: SupportedLanguage.values
                          .map(
                            (lang) => DropdownMenuItem(
                              value: lang,
                              child: Text(lang.labelEs),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        if (value != null) setState(() => _source = value);
                      },
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: IconButton.filledTonal(
                      tooltip: 'Intercambiar idiomas',
                      onPressed: _swapLanguages,
                      icon: const Icon(Icons.swap_horiz),
                    ),
                  ),
                  Expanded(
                    child: DropdownButtonFormField<SupportedLanguage>(
                      initialValue: _target,
                      decoration: const InputDecoration(
                        labelText: 'Destino',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      items: SupportedLanguage.values
                          .map(
                            (lang) => DropdownMenuItem(
                              value: lang,
                              child: Text(lang.labelEs),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        if (value != null) setState(() => _target = value);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _inputController,
                minLines: 4,
                maxLines: 8,
                decoration: InputDecoration(
                  hintText: 'Escribe o pega el texto a traducir...',
                  filled: true,
                  fillColor: scheme.surfaceContainerHigh,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  suffixIcon: IconButton(
                    tooltip: 'Limpiar texto',
                    onPressed: () => setState(() {
                      _inputController.clear();
                      _result = null;
                      _error = null;
                    }),
                    icon: const Icon(Icons.clear),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  ActionChip(
                    avatar: const Icon(Icons.bolt, size: 16),
                    label: const Text('Ejemplo técnico'),
                    onPressed: () {
                      setState(() {
                        _source = SupportedLanguage.es;
                        _target = SupportedLanguage.en;
                        _inputController.text =
                            'Esta aplicación Flutter consume modelos de inteligencia artificial de Hugging Face para traducir, redactar y resumir textos en tiempo real.';
                      });
                    },
                  ),
                  ActionChip(
                    avatar: const Icon(Icons.flight_takeoff, size: 16),
                    label: const Text('Ejemplo viaje'),
                    onPressed: () {
                      setState(() {
                        _source = SupportedLanguage.en;
                        _target = SupportedLanguage.es;
                        _inputController.text =
                            'Could you recommend a quiet café nearby with reliable Wi-Fi and good espresso?';
                      });
                    },
                  ),
                ],
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _isLoading ? null : _translate,
                icon: _isLoading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.translate),
                label: Text(_isLoading ? 'Traduciendo...' : 'Traducir'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 14),
                _ErrorNotice(
                  message: _error!,
                  onOpenSettings: widget.onOpenSettings,
                ),
              ],
              if (_result != null) ...[
                const SizedBox(height: 16),
                ResultCard(
                  title: 'Traducción (${_target.labelEs})',
                  result: _result!,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ErrorNotice extends StatelessWidget {
  const _ErrorNotice({
    required this.message,
    required this.onOpenSettings,
  });

  final String message;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: scheme.errorContainer.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: scheme.error.withValues(alpha: 0.6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.error_outline, color: scheme.error, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  message,
                  style: TextStyle(color: scheme.onErrorContainer),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: onOpenSettings,
              icon: const Icon(Icons.settings_outlined, size: 16),
              label: const Text('Ir a Ajustes'),
            ),
          ),
        ],
      ),
    );
  }
}
