import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_error.dart';
import 'conversation_models.dart';

final conversationRepositoryProvider = Provider<ConversationRepository>(
  (ref) => ConversationRepository(ref.watch(dioProvider)),
);

/// Chamadas HTTP de conversas, mensagens e pesquisa.
class ConversationRepository {
  ConversationRepository(this._dio);

  final Dio _dio;

  /// As conversas mais recentes (separador Conversas: só as remotas).
  Future<List<Conversation>> list({int page = 0, int size = 30, String? type = 'REMOTE'}) async =>
      (await listPage(page: page, size: size, type: type)).content;

  /// Uma página com filtros opcionais: [type] `REMOTE` / `FACE_TO_FACE` e [query] (pessoa,
  /// cidade, país ou língua). É o que o Histórico usa.
  Future<ConversationPage> listPage({int page = 0, int size = 20, String? type, String? query}) =>
      _guard(() async {
        final response = await _dio.get<Map<String, dynamic>>(
          '/conversations',
          queryParameters: {
            'page': page,
            'size': size,
            if (type != null) 'type': type,
            if (query != null && query.trim().isNotEmpty) 'q': query.trim(),
          },
        );
        return ConversationPage.fromJson(response.data!);
      });

  /// Cara-a-cara: muda a língua de um dos lados (botão de língua de cada metade).
  Future<Conversation> changeLanguage(String conversationId, String participantId, String language) =>
      _guard(() async {
        final response = await _dio.patch<Map<String, dynamic>>(
          '/conversations/$conversationId/participants/$participantId',
          data: {'language': language},
        );
        return Conversation.fromJson(response.data!);
      });

  Future<Conversation> get(String id) => _guard(() async {
        final response = await _dio.get<Map<String, dynamic>>('/conversations/$id');
        return Conversation.fromJson(response.data!);
      });

  Future<Conversation> createRemote(String inviteeId, {Map<String, double>? location}) =>
      _guard(() async {
        final response = await _dio.post<Map<String, dynamic>>(
          '/conversations/remote',
          data: {'inviteeId': inviteeId, if (location != null) 'location': location},
        );
        return Conversation.fromJson(response.data!);
      });

  Future<Conversation> createFaceToFace(
    String guestName,
    String guestLanguage, {
    Map<String, double>? location,
  }) =>
      _guard(() async {
        final response = await _dio.post<Map<String, dynamic>>(
          '/conversations/face-to-face',
          data: {
            'guestName': guestName,
            'guestLanguage': guestLanguage,
            if (location != null) 'location': location,
          },
        );
        return Conversation.fromJson(response.data!);
      });

  Future<Conversation> end(String id) => _guard(() async {
        final response = await _dio.post<Map<String, dynamic>>('/conversations/$id/end');
        return Conversation.fromJson(response.data!);
      });

  Future<void> markRead(String id) => _guard(() => _dio.post<void>('/conversations/$id/read'));

  Future<void> delete(String id) => _guard(() => _dio.delete<void>('/conversations/$id'));

  Future<MessagePage> messages(String conversationId, {String? before, int limit = 30}) =>
      _guard(() async {
        final response = await _dio.get<Map<String, dynamic>>(
          '/conversations/$conversationId/messages',
          queryParameters: {'limit': limit, if (before != null) 'before': before},
        );
        return MessagePage.fromJson(response.data!);
      });

  Future<ChatMessage> sendText(String conversationId, String text, {String? speakerParticipantId}) =>
      _guard(() async {
        final response = await _dio.post<Map<String, dynamic>>(
          '/conversations/$conversationId/messages',
          data: {
            'text': text,
            if (speakerParticipantId != null) 'speakerParticipantId': speakerParticipantId,
          },
        );
        return ChatMessage.fromJson(response.data!);
      });

  /// Envia um ficheiro de áudio (m4a). O servidor transcreve, traduz e devolve a mensagem.
  /// Envia uma gravação. [onUploaded] é chamado quando o ficheiro acabou de subir (a partir
  /// daí o servidor está a transcrever e a traduzir) — o painel de voz usa-o para passar de
  /// «A processar» para «A traduzir».
  Future<ChatMessage> sendVoice(
    String conversationId,
    String filePath, {
    String? speakerParticipantId,
    void Function()? onUploaded,
  }) =>
      _guard(() async {
        final form = FormData.fromMap({
          'file': await MultipartFile.fromFile(filePath, filename: 'voice.m4a'),
        });
        final response = await _dio.post<Map<String, dynamic>>(
          '/conversations/$conversationId/messages/audio',
          data: form,
          queryParameters: {
            if (speakerParticipantId != null) 'speakerParticipantId': speakerParticipantId,
          },
          options: Options(receiveTimeout: const Duration(seconds: 60)),
          onSendProgress: (sent, total) {
            if (total > 0 && sent >= total) onUploaded?.call();
          },
        );
        return ChatMessage.fromJson(response.data!);
      });

  Future<List<UserSummary>> searchUsers(String query) => _guard(() async {
        final response =
            await _dio.get<List<dynamic>>('/users/search', queryParameters: {'q': query});
        return response.data!.map((e) => UserSummary.fromJson(e as Map<String, dynamic>)).toList();
      });

  Future<List<MessageSearchResult>> searchMessages(String query) => _guard(() async {
        final response =
            await _dio.get<List<dynamic>>('/messages/search', queryParameters: {'q': query});
        return response.data!
            .map((e) => MessageSearchResult.fromJson(e as Map<String, dynamic>))
            .toList();
      });

  /// Converte qualquer erro de rede num [ApiError] com mensagem legível.
  Future<T> _guard<T>(Future<T> Function() call) async {
    try {
      return await call();
    } catch (e) {
      throw ApiError.from(e);
    }
  }
}
