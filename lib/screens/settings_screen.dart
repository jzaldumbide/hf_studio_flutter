import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../models/ai_provider_config.dart';
import '../models/ai_task_models.dart';
import '../models/hf_hub_model.dart';
import '../services/hf_ai_client.dart';
import '../services/hf_hub_service.dart';

/// Provider configuration screen with 1-tap free presets, connection tester,
/// live Hugging Face Hub model explorer (100% free public API), and recent history.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    required this.config,
    required this.history,
    required this.client,
    required this.hubService,
    required this.onSaveConfig,
    required this.onClearHistory,
  });

  final AiProviderConfig config;
  final List<HistoryEntry> history;
  final HfAiClient client;
  final HfHubService hubService;
  final Future<void> Function(AiProviderConfig config) onSaveConfig;
  final Future<void> Function() onClearHistory;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late AiProviderType _type;
  late String _presetName;
  late TextEditingController _baseUrlCtrl;
  late TextEditingController _modelCtrl;
  late TextEditingController _apiKeyCtrl;
  late TextEditingController _translateEpCtrl;
  late TextEditingController _generateEpCtrl;
  late TextEditingController _summarizeEpCtrl;

  bool _obscureKey = true;
  bool _isTesting = false;
  String? _testFeedback;
  bool _testSuccess = false;

  @override
  void initState() {
    super.initState();
    _syncFromConfig(widget.config);
  }

  void _syncFromConfig(AiProviderConfig cfg) {
    _type = cfg.type;
    _presetName = cfg.presetName;
    _baseUrlCtrl = TextEditingController(text: cfg.baseUrl);
    _modelCtrl = TextEditingController(text: cfg.model);
    _apiKeyCtrl = TextEditingController(text: cfg.apiKey);
    _translateEpCtrl = TextEditingController(text: cfg.spaceTranslateEndpoint);
    _generateEpCtrl = TextEditingController(text: cfg.spaceGenerateEndpoint);
    _summarizeEpCtrl = TextEditingController(text: cfg.spaceSummarizeEndpoint);
  }

  @override
  void dispose() {
    _baseUrlCtrl.dispose();
    _modelCtrl.dispose();
    _apiKeyCtrl.dispose();
    _translateEpCtrl.dispose();
    _generateEpCtrl.dispose();
    _summarizeEpCtrl.dispose();
    super.dispose();
  }

  AiProviderConfig _buildCurrentConfig() {
    return AiProviderConfig(
      type: _type,
      presetName: _presetName,
      baseUrl: _baseUrlCtrl.text.trim(),
      model: _modelCtrl.text.trim(),
      apiKey: _apiKeyCtrl.text.trim(),
      spaceTranslateEndpoint: _translateEpCtrl.text.trim().isEmpty
          ? 'translate'
          : _translateEpCtrl.text.trim(),
      spaceGenerateEndpoint: _generateEpCtrl.text.trim().isEmpty
          ? 'generate'
          : _generateEpCtrl.text.trim(),
      spaceSummarizeEndpoint: _summarizeEpCtrl.text.trim().isEmpty
          ? 'summarize'
          : _summarizeEpCtrl.text.trim(),
    );
  }

  void _applyPreset(AiProviderConfig preset) {
    setState(() {
      _type = preset.type;
      _presetName = preset.presetName;
      _baseUrlCtrl.text = preset.baseUrl;
      _modelCtrl.text = preset.model;
      _translateEpCtrl.text = preset.spaceTranslateEndpoint;
      _generateEpCtrl.text = preset.spaceGenerateEndpoint;
      _summarizeEpCtrl.text = preset.spaceSummarizeEndpoint;
      _testFeedback = null;
    });
  }

  Future<void> _save() async {
    final cfg = _buildCurrentConfig();
    await widget.onSaveConfig(cfg);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Configuración guardada: ${cfg.presetName}'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _testConnection() async {
    if (_isTesting) return;
    final cfg = _buildCurrentConfig();
    await widget.onSaveConfig(cfg);

    setState(() {
      _isTesting = true;
      _testFeedback = null;
    });

    try {
      final msg = await widget.client.testConnection(cfg);
      if (!mounted) return;
      setState(() {
        _isTesting = false;
        _testSuccess = true;
        _testFeedback = msg;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isTesting = false;
        _testSuccess = false;
        _testFeedback = error.toString();
      });
    }
  }

  Future<void> _openHfHubExplorer() async {
    final selectedModelId = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _HfHubExplorerSheet(hubService: widget.hubService),
    );
    if (selectedModelId != null && mounted) {
      setState(() {
        _modelCtrl.text = selectedModelId;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Modelo seleccionado del Hub: $selectedModelId'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dateFmt = DateFormat('dd/MM HH:mm');

    return Scaffold(
      appBar: AppBar(
        title: const Text('Ajustes y Proveedor IA'),
        actions: [
          TextButton.icon(
            onPressed: _openHfHubExplorer,
            icon: const Icon(Icons.explore_outlined, size: 18),
            label: const Text('HF Hub'),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                'Presets rápidos (elige una opción gratuita)',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: AiProviderConfig.presets.map((preset) {
                  final isSelected = _presetName == preset.presetName;
                  return ChoiceChip(
                    label: Text(preset.presetName),
                    selected: isSelected,
                    onSelected: (_) => _applyPreset(preset),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              Card(
                color: scheme.surfaceContainerHigh,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      DropdownButtonFormField<AiProviderType>(
                        initialValue: _type,
                        decoration: const InputDecoration(
                          labelText: 'Protocolo del proveedor',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                        items: AiProviderType.values
                            .map(
                              (t) => DropdownMenuItem(
                                value: t,
                                child: Text(t.label),
                              ),
                            )
                            .toList(),
                        onChanged: (value) {
                          if (value != null) {
                            setState(() => _type = value);
                          }
                        },
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _type.description,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: _baseUrlCtrl,
                        decoration: InputDecoration(
                          labelText: _type == AiProviderType.hfSpace
                              ? 'URL directa del Space (.hf.space)'
                              : 'Base URL de la API',
                          hintText: _type == AiProviderType.hfSpace
                              ? 'https://tu-usuario-hf-studio.hf.space'
                              : 'https://api.groq.com/openai/v1',
                          border: const OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _modelCtrl,
                              decoration: const InputDecoration(
                                labelText: 'ID del modelo',
                                hintText: 'Qwen/Qwen2.5-7B-Instruct',
                                border: OutlineInputBorder(),
                                isDense: true,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          IconButton.filledTonal(
                            tooltip: 'Buscar modelos en Hugging Face Hub',
                            onPressed: _openHfHubExplorer,
                            icon: const Icon(Icons.search),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _apiKeyCtrl,
                        obscureText: _obscureKey,
                        decoration: InputDecoration(
                          labelText: _type == AiProviderType.hfSpace
                              ? 'HF Token (opcional, solo si el Space es privado)'
                              : 'API Key / HF_TOKEN (opcional en localhost)',
                          border: const OutlineInputBorder(),
                          isDense: true,
                          suffixIcon: IconButton(
                            onPressed: () =>
                                setState(() => _obscureKey = !_obscureKey),
                            icon: Icon(
                              _obscureKey
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                            ),
                          ),
                        ),
                      ),
                      if (_type == AiProviderType.hfSpace) ...[
                        const SizedBox(height: 14),
                        Text(
                          'Endpoints Gradio del Space',
                          style: Theme.of(context).textTheme.labelMedium,
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _translateEpCtrl,
                                decoration: const InputDecoration(
                                  labelText: 'Traducir',
                                  border: OutlineInputBorder(),
                                  isDense: true,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: TextField(
                                controller: _generateEpCtrl,
                                decoration: const InputDecoration(
                                  labelText: 'Generar',
                                  border: OutlineInputBorder(),
                                  isDense: true,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: TextField(
                                controller: _summarizeEpCtrl,
                                decoration: const InputDecoration(
                                  labelText: 'Resumir',
                                  border: OutlineInputBorder(),
                                  isDense: true,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _isTesting ? null : _testConnection,
                              icon: _isTesting
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Icon(Icons.wifi_tethering),
                              label: Text(
                                _isTesting ? 'Probando...' : 'Probar conexión',
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: FilledButton.icon(
                              onPressed: _save,
                              icon: const Icon(Icons.save_outlined),
                              label: const Text('Guardar'),
                            ),
                          ),
                        ],
                      ),
                      if (_testFeedback != null) ...[
                        const SizedBox(height: 12),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: (_testSuccess
                                    ? const Color(0xFF34D399)
                                    : scheme.error)
                                .withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            _testFeedback!,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: _testSuccess
                                  ? const Color(0xFF6EE7B7)
                                  : scheme.error,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Historial reciente (${widget.history.length})',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (widget.history.isNotEmpty)
                    TextButton.icon(
                      onPressed: widget.onClearHistory,
                      icon: const Icon(Icons.delete_sweep_outlined, size: 18),
                      label: const Text('Limpiar'),
                    ),
                ],
              ),
              if (widget.history.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    'Tus traducciones, textos generados y resúmenes aparecerán aquí.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                )
              else
                ...widget.history.map((item) {
                  return Card(
                    margin: const EdgeInsets.only(top: 8),
                    color: scheme.surfaceContainer,
                    child: ListTile(
                      dense: true,
                      leading: Icon(switch (item.taskType) {
                        'translate' => Icons.translate,
                        'summarize' => Icons.summarize_outlined,
                        _ => Icons.auto_awesome,
                      }),
                      title: Text(
                        item.inputPreview,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(
                        item.outputText,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: Text(
                        dateFmt.format(item.createdAt),
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                    ),
                  );
                }),
            ],
          ),
        ),
      ),
    );
  }
}

class _HfHubExplorerSheet extends StatefulWidget {
  const _HfHubExplorerSheet({required this.hubService});

  final HfHubService hubService;

  @override
  State<_HfHubExplorerSheet> createState() => _HfHubExplorerSheetState();
}

class _HfHubExplorerSheetState extends State<_HfHubExplorerSheet> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _pipelineTag = 'text-generation';
  bool _isLoading = true;
  List<HfHubModel> _models = const [];
  String? _error;

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _fetch() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final list = await widget.hubService.searchModels(
        query: _searchCtrl.text,
        pipelineTag: _pipelineTag,
      );
      if (!mounted) return;
      setState(() {
        _models = list;
        _isLoading = false;
      });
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
    return SafeArea(
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.72,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Explorar Hugging Face Hub (API pública gratuita)',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _searchCtrl,
                      onSubmitted: (_) => _fetch(),
                      decoration: const InputDecoration(
                        hintText: 'Ej. Qwen, opus-mt, bart, llama...',
                        prefixIcon: Icon(Icons.search),
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: _fetch,
                    child: const Text('Buscar'),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                children: [
                  for (final entry in const [
                    ('text-generation', 'Generación'),
                    ('translation', 'Traducción'),
                    ('summarization', 'Resumen'),
                  ])
                    ChoiceChip(
                      label: Text(entry.$2),
                      selected: _pipelineTag == entry.$1,
                      onSelected: (_) {
                        setState(() => _pipelineTag = entry.$1);
                        _fetch();
                      },
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Expanded(
                child: _isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : _error != null
                        ? Center(child: Text(_error!))
                        : ListView.separated(
                            itemCount: _models.length,
                            separatorBuilder: (_, _) =>
                                const Divider(height: 1),
                            itemBuilder: (context, index) {
                              final model = _models[index];
                              return ListTile(
                                dense: true,
                                title: Text(
                                  model.id,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                subtitle: Text(
                                  '${model.pipelineTag ?? 'model'} • ↓ ${model.formattedDownloads} • ♥ ${model.likes}',
                                ),
                                trailing: const Icon(Icons.chevron_right),
                                onTap: () =>
                                    Navigator.of(context).pop(model.id),
                              );
                            },
                          ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
