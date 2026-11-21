import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_error.dart';

final agentRepositoryProvider = Provider<AgentRepository>(
  (ref) => AgentRepository(ref.watch(dioProvider)),
);

/// O servidor tem o agente ligado? (se não, o botão «Agente» nem aparece).
final agentEnabledProvider = FutureProvider<bool>((ref) async {
  try {
    return await ref.read(agentRepositoryProvider).isEnabled();
  } catch (_) {
    return false;
  }
});

/// Uma resposta sugerida: o que eu digo ([text]) e o que a outra pessoa recebe ([translation]).
class Suggestion {
  const Suggestion(this.text, this.translation);

  final String text;
  final String translation;
}

/// Uma expressão explicada («Unas cañas» → «Uma caña é um copo pequeno de cerveja…»).
class ExplainedTerm {
  const ExplainedTerm(this.term, this.meaning);

  final String term;
  final String meaning;
}

/// A explicação estruturada de uma mensagem (separador «Explicar»).
class Explanation {
  const Explanation({required this.explanation, required this.terms, this.culturalNote});

  /// Uma ou duas frases sobre o sentido geral (pode vir vazia quando há termos).
  final String explanation;
  final List<ExplainedTerm> terms;

  /// Cartão «Diferença cultural» (null = não há).
  final String? culturalNote;

  factory Explanation.fromJson(Map<String, dynamic> json) => Explanation(
        explanation: json['explanation'] as String? ?? '',
        terms: (json['terms'] as List<dynamic>? ?? const [])
            .map((e) => e as Map<String, dynamic>)
            .map((e) => ExplainedTerm(e['term'] as String? ?? '', e['meaning'] as String? ?? ''))
            .where((t) => t.term.isNotEmpty && t.meaning.isNotEmpty)
            .toList(),
        culturalNote: (json['culturalNote'] as String?)?.trim().isEmpty ?? true
            ? null
            : json['culturalNote'] as String,
      );
}

/// O resumo de uma conversa (separador «Resumo» e cartão no Detalhe).
class ConversationSummary {
  const ConversationSummary(this.summary, this.pending, this.createdAt);

  final String summary;

  /// O que ficou por fazer («Receber a localização do bar.»).
  final List<String> pending;
  final DateTime createdAt;

  factory ConversationSummary.fromJson(Map<String, dynamic> json) => ConversationSummary(
        json['summary'] as String? ?? '',
        (json['pending'] as List<dynamic>? ?? const []).map((e) => '$e').toList(),
        DateTime.parse(json['createdAt'] as String),
      );

  /// Texto para «Copiar resumo».
  String toClipboardText() =>
      pending.isEmpty ? summary : '$summary\n\nPendente:\n${pending.map((p) => '• $p').join('\n')}';
}

class AgentRepository {
  AgentRepository(this._dio);

  final Dio _dio;

  Future<bool> isEnabled() async {
    final response = await _dio.get<Map<String, dynamic>>('/agent/status');
    return response.data!['enabled'] as bool? ?? false;
  }

  Future<Explanation> explain(String messageId) => _guard(() async {
        final response = await _dio.post<Map<String, dynamic>>(
          '/messages/$messageId/explanation',
          options: Options(receiveTimeout: const Duration(seconds: 60)),
        );
        return Explanation.fromJson(response.data!);
      });

  Future<List<Suggestion>> suggestions(String conversationId) => _guard(() async {
        final response = await _dio.get<Map<String, dynamic>>(
          '/conversations/$conversationId/suggestions',
          options: Options(receiveTimeout: const Duration(seconds: 60)),
        );
        return (response.data!['suggestions'] as List<dynamic>? ?? const [])
            .map((e) => e as Map<String, dynamic>)
            .map((e) => Suggestion(e['text'] as String? ?? '', e['translation'] as String? ?? ''))
            .where((s) => s.text.isNotEmpty)
            .toList();
      });

  Future<ConversationSummary> summarize(String conversationId) => _guard(() async {
        final response = await _dio.post<Map<String, dynamic>>(
          '/conversations/$conversationId/summary',
          options: Options(receiveTimeout: const Duration(seconds: 60)),
        );
        return ConversationSummary.fromJson(response.data!);
      });

  /// O último resumo guardado, ou null se ainda não houver (404). Não chama o modelo.
  Future<ConversationSummary?> latestSummary(String conversationId) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>('/conversations/$conversationId/summary');
      return ConversationSummary.fromJson(response.data!);
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) return null;
      throw ApiError.from(e);
    } catch (e) {
      throw ApiError.from(e);
    }
  }

  Future<T> _guard<T>(Future<T> Function() call) async {
    try {
      return await call();
    } catch (e) {
      throw ApiError.from(e);
    }
  }
}
