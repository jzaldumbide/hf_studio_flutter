import 'package:material_ui/material_ui.dart';

import '../models/ai_provider_config.dart';
import '../models/ai_task_models.dart';
import '../services/hf_ai_client.dart';
import '../services/hf_hub_service.dart';
import '../services/settings_storage.dart';
import 'generate_screen.dart';
import 'settings_screen.dart';
import 'summarize_screen.dart';
import 'translate_screen.dart';

/// Main application shell switching between Translation, Generation, Summarization, and Settings.
class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    this.storage = const SettingsStorage(),
    this.client,
    this.hubService,
  });

  final SettingsStorage storage;
  final HfAiClient? client;
  final HfHubService? hubService;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final HfAiClient _client;
  late final HfHubService _hubService;

  int _selectedIndex = 0;
  AiProviderConfig _config = AiProviderConfig.defaultConfig;
  List<HistoryEntry> _history = const [];

  @override
  void initState() {
    super.initState();
    _client = widget.client ?? HfAiClient();
    _hubService = widget.hubService ?? HfHubService();
    _loadPersistedState();
  }

  Future<void> _loadPersistedState() async {
    final config = await widget.storage.loadConfig();
    final history = await widget.storage.loadHistory();
    if (!mounted) return;
    setState(() {
      _config = config;
      _history = history;
    });
  }

  Future<void> _handleSaveConfig(AiProviderConfig updated) async {
    await widget.storage.saveConfig(updated);
    if (!mounted) return;
    setState(() => _config = updated);
  }

  Future<void> _handleHistoryAdded(HistoryEntry entry) async {
    final updated = await widget.storage.addHistoryEntry(entry);
    if (!mounted) return;
    setState(() => _history = updated);
  }

  Future<void> _handleClearHistory() async {
    await widget.storage.clearHistory();
    if (!mounted) return;
    setState(() => _history = const []);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          TranslateScreen(
            config: _config,
            client: _client,
            onOpenSettings: () => setState(() => _selectedIndex = 3),
            onHistoryAdded: _handleHistoryAdded,
          ),
          GenerateScreen(
            config: _config,
            client: _client,
            onOpenSettings: () => setState(() => _selectedIndex = 3),
            onHistoryAdded: _handleHistoryAdded,
          ),
          SummarizeScreen(
            config: _config,
            client: _client,
            onOpenSettings: () => setState(() => _selectedIndex = 3),
            onHistoryAdded: _handleHistoryAdded,
          ),
          SettingsScreen(
            key: ValueKey(_config.encodeJson()),
            config: _config,
            history: _history,
            client: _client,
            hubService: _hubService,
            onSaveConfig: _handleSaveConfig,
            onClearHistory: _handleClearHistory,
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) =>
            setState(() => _selectedIndex = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.translate_outlined),
            selectedIcon: Icon(Icons.translate),
            label: 'Traducir',
          ),
          NavigationDestination(
            icon: Icon(Icons.auto_awesome_outlined),
            selectedIcon: Icon(Icons.auto_awesome),
            label: 'Generar',
          ),
          NavigationDestination(
            icon: Icon(Icons.summarize_outlined),
            selectedIcon: Icon(Icons.summarize),
            label: 'Resumir',
          ),
          NavigationDestination(
            icon: Icon(Icons.tune_outlined),
            selectedIcon: Icon(Icons.tune),
            label: 'Ajustes',
          ),
        ],
      ),
    );
  }
}
