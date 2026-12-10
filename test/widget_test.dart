import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:hf_studio_flutter/models/ai_provider_config.dart';
import 'package:hf_studio_flutter/models/ai_task_models.dart';
import 'package:hf_studio_flutter/screens/translate_screen.dart';
import 'package:hf_studio_flutter/services/hf_ai_client.dart';
import 'package:hf_studio_flutter/services/hf_hub_service.dart';
import 'package:hf_studio_flutter/services/settings_storage.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('HfAiClient - Gradio Spaces SSE & OpenAI-compatible', () {
    test('translates via Hugging Face Space two-step Gradio SSE API', () async {
      final mockHttp = MockClient((request) async {
        if (request.method == 'POST' &&
            request.url.path == '/gradio_api/call/translate') {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          expect(body['data'], ['Hola mundo', 'es', 'en']);
          return http.Response(
            jsonEncode({'event_id': 'evt_12345'}),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        if (request.method == 'GET' &&
            request.url.path == '/gradio_api/call/translate/evt_12345') {
          const sse = 'event: status\n'
              'data: {"status":"QUEUED"}\n\n'
              'event: complete\n'
              'data: ["Hello world"]\n\n';
          return http.Response(sse, 200);
        }
        return http.Response('Not found', 404);
      });

      final client = HfAiClient(httpClient: mockHttp);
      const config = AiProviderConfig(
        type: AiProviderType.hfSpace,
        presetName: 'Mi Space Gratis',
        baseUrl: 'https://demo-hf-studio.hf.space',
        model: 'Qwen/Qwen2.5-0.5B-Instruct',
      );

      final result = await client.translate(
        text: 'Hola mundo',
        source: SupportedLanguage.es,
        target: SupportedLanguage.en,
        config: config,
      );

      expect(result.text, 'Hello world');
      expect(result.providerLabel, 'Mi Space Gratis');
    });

    test('generates text via OpenAI-compatible provider and maps HTTP 402 cleanly', () async {
      final okHttp = MockClient((request) async {
        expect(
          request.url.toString(),
          'https://api.groq.com/openai/v1/chat/completions',
        );
        expect(request.headers['Authorization'], 'Bearer test_key');
        return http.Response(
          jsonEncode({
            'choices': [
              {
                'message': {'content': 'Texto generado de prueba'},
              },
            ],
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });

      final client = HfAiClient(httpClient: okHttp);
      const groqCfg = AiProviderConfig(
        type: AiProviderType.openAiCompatible,
        presetName: 'Groq Free Tier',
        baseUrl: 'https://api.groq.com/openai/v1',
        model: 'llama-3.3-70b-versatile',
        apiKey: 'test_key',
      );

      final res = await client.generate(
        prompt: 'Saluda en español',
        style: GenerationStyle.balanced,
        temperature: 0.7,
        config: groqCfg,
      );
      expect(res.text, 'Texto generado de prueba');

      final paymentRequiredHttp = MockClient(
        (_) async => http.Response('{"error":"Payment Required"}', 402),
      );
      final routerClient = HfAiClient(httpClient: paymentRequiredHttp);
      const routerCfg = AiProviderConfig(
        type: AiProviderType.hfRouter,
        presetName: 'HF Inference Router',
        baseUrl: 'https://router.huggingface.co/v1',
        model: 'Qwen/Qwen2.5-7B-Instruct',
        apiKey: 'hf_free_token',
      );

      expect(
        () => routerClient.summarize(
          text: 'Texto largo de prueba para resumir.',
          format: SummaryFormat.short,
          config: routerCfg,
        ),
        throwsA(
          isA<AiClientException>().having((e) => e.statusCode, 'statusCode', 402),
        ),
      );
    });
  });

  group('HfHubService & SettingsStorage', () {
    test('parses public Hugging Face Hub model search response', () async {
      final mockHttp = MockClient((request) async {
        expect(request.url.host, 'huggingface.co');
        expect(request.url.path, '/api/models');
        return http.Response(
          jsonEncode([
            {
              'id': 'Qwen/Qwen2.5-0.5B-Instruct',
              'pipeline_tag': 'text-generation',
              'downloads': 1250000,
              'likes': 980,
            },
          ]),
          200,
        );
      });

      final hub = HfHubService(httpClient: mockHttp);
      final models = await hub.searchModels(
        query: 'Qwen',
        pipelineTag: 'text-generation',
      );

      expect(models, hasLength(1));
      expect(models.first.id, 'Qwen/Qwen2.5-0.5B-Instruct');
      expect(models.first.formattedDownloads, '1.3M');
    });

    test('persists and reloads AiProviderConfig and HistoryEntry list', () async {
      SharedPreferences.setMockInitialValues({});
      const storage = SettingsStorage();

      const customCfg = AiProviderConfig(
        type: AiProviderType.openAiCompatible,
        presetName: 'LM Studio Local (Gratis)',
        baseUrl: 'http://localhost:1234/v1',
        model: 'qwen2.5-3b',
      );
      await storage.saveConfig(customCfg);

      final loaded = await storage.loadConfig();
      expect(loaded.baseUrl, 'http://localhost:1234/v1');
      expect(loaded.model, 'qwen2.5-3b');
      expect(loaded.isConfigured, isTrue);

      final history = await storage.addHistoryEntry(
        HistoryEntry(
          taskType: 'translate',
          inputPreview: 'Hola',
          outputText: 'Hello',
          modelUsed: 'qwen2.5-3b',
          createdAt: DateTime(2026, 12, 10),
        ),
      );
      expect(history, hasLength(1));
      expect(history.first.outputText, 'Hello');
    });
  });

  group('UI Widgets', () {
    testWidgets('TranslateScreen runs translation and displays ResultCard', (tester) async {
      final mockHttp = MockClient((request) async {
        return http.Response(
          jsonEncode({
            'choices': [
              {
                'message': {'content': 'Good morning, Flutter!'},
              },
            ],
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });

      final client = HfAiClient(httpClient: mockHttp);
      const localCfg = AiProviderConfig(
        type: AiProviderType.openAiCompatible,
        presetName: 'LM Studio Local (Gratis)',
        baseUrl: 'http://localhost:1234/v1',
        model: 'local-model',
      );

      await tester.pumpWidget(
        MaterialApp(
          home: TranslateScreen(
            config: localCfg,
            client: client,
            onOpenSettings: () {},
            onHistoryAdded: (_) {},
          ),
        ),
      );

      await tester.enterText(find.byType(TextField), '¡Buenos días, Flutter!');
      await tester.tap(find.text('Traducir'));
      await tester.pumpAndSettle();

      expect(find.text('Good morning, Flutter!'), findsOneWidget);
    });
  });
}
