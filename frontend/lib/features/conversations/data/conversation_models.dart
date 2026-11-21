/// Modelos das conversas e mensagens (espelho dos DTOs do backend).
library;

DateTime? _date(Object? value) => value == null ? null : DateTime.parse(value as String);

class Participant {
  const Participant({
    required this.id,
    required this.userId,
    required this.displayName,
    required this.language,
    required this.guest,
    required this.online,
    required this.lastReadAt,
  });

  final String id;

  /// null para o convidado do modo cara-a-cara.
  final String? userId;
  final String displayName;
  final String language;
  final bool guest;
  final bool online;
  final DateTime? lastReadAt;

  factory Participant.fromJson(Map<String, dynamic> json) => Participant(
        id: json['id'] as String,
        userId: json['userId'] as String?,
        displayName: json['displayName'] as String,
        language: json['language'] as String,
        guest: json['guest'] as bool? ?? false,
        online: json['online'] as bool? ?? false,
        lastReadAt: _date(json['lastReadAt']),
      );

  Participant copyWith({bool? online, DateTime? lastReadAt, String? language}) => Participant(
        id: id,
        userId: userId,
        displayName: displayName,
        language: language ?? this.language,
        guest: guest,
        online: online ?? this.online,
        lastReadAt: lastReadAt ?? this.lastReadAt,
      );
}

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.conversationId,
    required this.senderParticipantId,
    required this.inputType,
    required this.originalText,
    required this.originalLanguage,
    required this.translatedText,
    required this.targetLanguage,
    required this.translationProvider,
    required this.createdAt,
  });

  final String id;
  final String conversationId;
  final String senderParticipantId;

  /// "TEXT" ou "VOICE".
  final String inputType;
  final String originalText;
  final String originalLanguage;
  final String translatedText;
  final String targetLanguage;
  final String translationProvider;
  final DateTime createdAt;

  bool get isVoice => inputType == 'VOICE';

  /// true se nenhum tradutor funcionou e a mensagem segue sem tradução.
  bool get untranslated => translationProvider == 'none';

  factory ChatMessage.fromJson(Map<String, dynamic> json) => ChatMessage(
        id: json['id'] as String,
        conversationId: json['conversationId'] as String,
        senderParticipantId: json['senderParticipantId'] as String,
        inputType: json['inputType'] as String? ?? 'TEXT',
        originalText: json['originalText'] as String,
        originalLanguage: json['originalLanguage'] as String,
        translatedText: json['translatedText'] as String,
        targetLanguage: json['targetLanguage'] as String,
        translationProvider: json['translationProvider'] as String? ?? '',
        createdAt: DateTime.parse(json['createdAt'] as String),
      );
}

class ConversationLocation {
  const ConversationLocation({this.latitude, this.longitude, this.city, this.country});

  final double? latitude;
  final double? longitude;
  final String? city;
  final String? country;

  String? get label {
    final parts = [city, country].whereType<String>().where((p) => p.isNotEmpty).toList();
    return parts.isEmpty ? null : parts.join(', ');
  }

  factory ConversationLocation.fromJson(Map<String, dynamic> json) => ConversationLocation(
        latitude: (json['latitude'] as num?)?.toDouble(),
        longitude: (json['longitude'] as num?)?.toDouble(),
        city: json['city'] as String?,
        country: json['country'] as String?,
      );
}

class Conversation {
  const Conversation({
    required this.id,
    required this.type,
    required this.status,
    required this.createdAt,
    required this.lastMessageAt,
    required this.location,
    required this.participants,
    required this.myParticipantId,
    required this.lastMessage,
    required this.unreadCount,
    this.endedAt,
    this.messageCount = 0,
  });

  final String id;

  /// "REMOTE" ou "FACE_TO_FACE".
  final String type;

  /// "ACTIVE" ou "ENDED".
  final String status;
  final DateTime createdAt;
  final DateTime? lastMessageAt;
  final ConversationLocation? location;
  final List<Participant> participants;
  final String? myParticipantId;
  final ChatMessage? lastMessage;
  final int unreadCount;
  final DateTime? endedAt;

  /// Número total de mensagens (Histórico, Detalhe, cartão do Mapa).
  final int messageCount;

  bool get isFaceToFace => type == 'FACE_TO_FACE';
  bool get isActive => status == 'ACTIVE';

  Participant? get me => participants.where((p) => p.id == myParticipantId).firstOrNull;

  /// "O outro" participante (numa conversa a dois).
  Participant? get other => participants.where((p) => p.id != myParticipantId).firstOrNull;

  String get title => other?.displayName ?? 'Conversa';

  DateTime get lastActivity => lastMessageAt ?? createdAt;

  /// A outra pessoa já leu esta mensagem? (o «Lida» / «Entregue» por baixo das minhas).
  bool isReadByOther(ChatMessage message) {
    final readAt = other?.lastReadAt;
    return readAt != null && !readAt.isBefore(message.createdAt);
  }

  /// «PT ⇄ ES»: a minha língua primeiro.
  String get languagePairCodes {
    final mine = me?.language ?? participants.firstOrNull?.language ?? '';
    final theirs = other?.language ?? mine;
    return '$mine|$theirs';
  }

  factory Conversation.fromJson(Map<String, dynamic> json) => Conversation(
        id: json['id'] as String,
        type: json['type'] as String,
        status: json['status'] as String,
        createdAt: DateTime.parse(json['createdAt'] as String),
        lastMessageAt: _date(json['lastMessageAt']),
        location: json['location'] == null
            ? null
            : ConversationLocation.fromJson(json['location'] as Map<String, dynamic>),
        participants: (json['participants'] as List<dynamic>)
            .map((e) => Participant.fromJson(e as Map<String, dynamic>))
            .toList(),
        myParticipantId: json['myParticipantId'] as String?,
        lastMessage: json['lastMessage'] == null
            ? null
            : ChatMessage.fromJson(json['lastMessage'] as Map<String, dynamic>),
        unreadCount: (json['unreadCount'] as num?)?.toInt() ?? 0,
        endedAt: _date(json['endedAt']),
        messageCount: (json['messageCount'] as num?)?.toInt() ?? 0,
      );

  Conversation copyWith({String? status, List<Participant>? participants}) => Conversation(
        id: id,
        type: type,
        status: status ?? this.status,
        createdAt: createdAt,
        lastMessageAt: lastMessageAt,
        location: location,
        participants: participants ?? this.participants,
        myParticipantId: myParticipantId,
        lastMessage: lastMessage,
        unreadCount: unreadCount,
        endedAt: endedAt,
        messageCount: messageCount,
      );
}

/// Uma página da listagem de conversas (o `PageResponse` do backend).
class ConversationPage {
  const ConversationPage(this.content, this.page, this.totalElements, this.totalPages);

  final List<Conversation> content;
  final int page;
  final int totalElements;
  final int totalPages;

  bool get hasMore => page + 1 < totalPages;

  factory ConversationPage.fromJson(Map<String, dynamic> json) => ConversationPage(
        (json['content'] as List<dynamic>)
            .map((e) => Conversation.fromJson(e as Map<String, dynamic>))
            .toList(),
        (json['page'] as num?)?.toInt() ?? 0,
        (json['totalElements'] as num?)?.toInt() ?? 0,
        (json['totalPages'] as num?)?.toInt() ?? 0,
      );
}

/// Uma página de mensagens (paginação por cursor).
class MessagePage {
  const MessagePage(this.items, this.nextCursor);

  /// Da mais recente para a mais antiga (ordem do servidor).
  final List<ChatMessage> items;
  final String? nextCursor;

  factory MessagePage.fromJson(Map<String, dynamic> json) => MessagePage(
        (json['items'] as List<dynamic>)
            .map((e) => ChatMessage.fromJson(e as Map<String, dynamic>))
            .toList(),
        json['nextCursor'] as String?,
      );
}

/// Resultado da pesquisa de pessoas.
class UserSummary {
  const UserSummary(this.id, this.name, this.nativeLanguage, this.online);

  final String id;
  final String name;
  final String nativeLanguage;
  final bool online;

  factory UserSummary.fromJson(Map<String, dynamic> json) => UserSummary(
        json['id'] as String,
        json['name'] as String,
        json['nativeLanguage'] as String,
        json['online'] as bool? ?? false,
      );
}

/// Resultado da pesquisa no histórico.
class MessageSearchResult {
  const MessageSearchResult({
    required this.messageId,
    required this.conversationId,
    required this.otherParticipantName,
    required this.originalText,
    required this.translatedText,
    required this.createdAt,
  });

  final String messageId;
  final String conversationId;
  final String? otherParticipantName;
  final String originalText;
  final String translatedText;
  final DateTime createdAt;

  factory MessageSearchResult.fromJson(Map<String, dynamic> json) => MessageSearchResult(
        messageId: json['messageId'] as String,
        conversationId: json['conversationId'] as String,
        otherParticipantName: json['otherParticipantName'] as String?,
        originalText: json['originalText'] as String,
        translatedText: json['translatedText'] as String,
        createdAt: DateTime.parse(json['createdAt'] as String),
      );
}
