/// Lets Gemini choose the Investigator's tools. Opt-in: used only when the app
/// is built with --dart-define=GEMINI_API_KEY=... Only masked facts are sent.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'investigator.dart';

class GeminiPlanner implements AgentPlanner {
  const GeminiPlanner(this.apiKey);
  final String apiKey;

  static const _model = 'gemini-3.8-flash';

  static const _instructions =
      'You investigate a payment screenshot that a shop could not verify. Use the tools to '
      'gather facts, then call finish with one action and a one-sentence reason. Never say '
      'a payment is confirmed.';

  static final List<Map<String, Object>> _tools = [
    {'name': 'check_tracking', 'description': 'Was payment tracking down at that time?'},
    {'name': 'find_near_payments', 'description': 'Count unused payments that nearly match.'},
    {'name': 'recheck', 'description': 'Run the matcher again without saving anything.'},
    {
      'name': 'finish',
      'description': 'Give the recommendation.',
      'parameters': {
        'type': 'object',
        'properties': {
          'action': {'type': 'string', 'enum': [for (final a in AgentAction.values) a.name]},
          'reason': {'type': 'string'},
        },
        'required': ['action', 'reason'],
      },
    },
  ];

  // The model's own turns are kept as returned (they may carry thought signatures).
  static final _turns = Expando<List<Object?>>();

  static Object? _callId(Object? turn) => ((turn as Map)['parts'] as List).first['functionCall']['id'];

  @override
  Future<(String, Map<String, Object?>)?> next(String caseSummary,
      List<(String, Map<String, Object?>, Map<String, Object?>)> done) async {
    final turns = _turns[done] ??= <Object?>[];
    final contents = <Object?>[
      {
        'role': 'user',
        'parts': [
          {'text': caseSummary}
        ]
      },
      for (var i = 0; i < done.length; i++) ...[
        turns[i],
        {
          'role': 'user',
          'parts': [
            {
              'functionResponse': {
                // Echo the call's id so the model can pair result with request.
                if (_callId(turns[i]) != null) 'id': _callId(turns[i]),
                'name': done[i].$1,
                'response': done[i].$3,
              }
            }
          ]
        },
      ],
    ];

    final client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
    try {
      final request = await client.postUrl(Uri.https(
          'generativelanguage.googleapis.com', '/v1beta/models/$_model:generateContent'));
      request.headers
        ..contentType = ContentType.json
        ..set('x-goog-api-key', apiKey);
      request.add(utf8.encode(jsonEncode(<String, Object?>{
        'systemInstruction': {
          'parts': [
            {'text': _instructions}
          ]
        },
        'contents': contents,
        // The default is medium; low answers sooner and is enough to pick a tool.
        'generationConfig': {
          'thinkingConfig': {'thinkingLevel': 'low'}
        },
        'tools': [
          {'functionDeclarations': _tools}
        ],
        'toolConfig': {
          'functionCallingConfig': {'mode': 'ANY'}
        },
      })));
      final response = await request.close().timeout(const Duration(seconds: 90));
      final body = await response.transform(utf8.decoder).join();
      if (response.statusCode != 200) {
        // Status and Google's own message, so the screen can say what went wrong.
        var detail = '';
        try {
          detail = '${(jsonDecode(body) as Map)['error']['message']}';
        } catch (_) {}
        throw PlannerFailure('HTTP ${response.statusCode} $detail'.replaceAll(apiKey, '***'));
      }
      final content = (jsonDecode(body) as Map)['candidates'][0]['content'] as Map;
      // One tool per turn keeps the history simple: keep only the first call.
      final part = (content['parts'] as List).firstWhere((p) => p['functionCall'] != null);
      turns.add({
        'role': 'model',
        'parts': [part]
      });
      final call = part['functionCall'] as Map;
      return (
        call['name'] as String,
        Map<String, Object?>.from(call['args'] as Map? ?? const {})
      );
    } on SocketException {
      throw const PlannerFailure('no network connection');
    } on HandshakeException {
      throw const PlannerFailure('secure connection failed');
    } on TimeoutException {
      throw const PlannerFailure('timed out');
    } finally {
      client.close(force: true);
    }
  }
}
