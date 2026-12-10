import 'package:material_ui/material_ui.dart';

import '../models/ai_provider_config.dart';
import '../models/ai_task_models.dart';
import '../services/hf_ai_client.dart';
import '../widgets/provider_status_banner.dart';
import '../widgets/result_card.dart';

/// Text generation studio screen with tone presets and creativity (temperature) control.
class GenerateScreen extends StatefulWidget {
  const GenerateScreen({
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
  State<GenerateScreen> createState() => _GenerateScreenState();
}

class _GenerateScreenState extends State<GenerateScreen> {
  final TextEditingController _promptController = TextEditingController();
  GenerationStyle _style = GenerationStyle.balanced;
  double _temperature = 0.7;
  bool _isLoading = false;
  AiResult? _result;
  String? _error;

  @override
  void dispose() {
    _promptController.dispose();
    super.dispose();
  }

  Future<void> _generate() async {
    if (_isLoading) return;
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final res = await widget.client.generate(
        prompt: _promptController.text,
        style: _style,
        temperature: _temperature,
        config: widget.config,
      );
      if (!mounted) return;
      setState(() {
        _result = res;
        _isLoading = false;
      });
      widget.onHistoryAdded(
        HistoryEntry(
          taskType: 'generate',
          inputPreview: _promptController.text.trim(),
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
      appBar: AppBar(title: const Text('Generación de Texto')),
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
              Text(
                'Estilo de respuesta',
                style: Theme.of(context).textTheme.labelLarge,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: GenerationStyle.values.map((style) {
                  return ChoiceChip(
                    label: Text(style.label),
                    selected: style == _style,
                    onSelected: (_) => setState(() => _style = style),
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _promptController,
                minLines: 4,
                maxLines: 8,
                decoration: InputDecoration(
                  hintText:
                      'Describe lo que quieres redactar, explicar o generar...',
                  filled: true,
                  fillColor: scheme.surfaceContainerHigh,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  ActionChip(
                    label: const Text('Idea de app Flutter'),
                    onPressed: () {
                      setState(() {
                        _style = GenerationStyle.creative;
                        _promptController.text =
                            'Propón 3 ideas innovadoras de apps móviles en Flutter que usen inteligencia artificial abierta de Hugging Face.';
                      });
                    },
                  ),
                  ActionChip(
                    label: const Text('Correo profesional'),
                    onPressed: () {
                      setState(() {
                        _style = GenerationStyle.professional;
                        _promptController.text =
                            'Redacta un correo breve presentando el avance de nuestro prototipo móvil multiplataforma.';
                      });
                    },
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Icon(Icons.thermostat_outlined, size: 18),
                  const SizedBox(width: 6),
                  Text(
                    'Creatividad (temperature): ${_temperature.toStringAsFixed(1)}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  Expanded(
                    child: Slider(
                      value: _temperature,
                      min: 0.0,
                      max: 1.2,
                      divisions: 12,
                      onChanged: (v) => setState(() => _temperature = v),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              FilledButton.icon(
                onPressed: _isLoading ? null : _generate,
                icon: _isLoading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.auto_awesome),
                label: Text(_isLoading ? 'Generando...' : 'Generar texto'),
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
                  title: 'Texto generado (${_style.label})',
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
