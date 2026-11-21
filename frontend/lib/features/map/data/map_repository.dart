import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_error.dart';
import '../../conversations/data/conversation_models.dart';

final mapRepositoryProvider = Provider<MapRepository>(
  (ref) => MapRepository(ref.watch(dioProvider)),
);

final mapStatsProvider = FutureProvider.autoDispose<MapStats>(
  (ref) => ref.read(mapRepositoryProvider).stats(),
);

/// Um círculo no mapa: [count] conversas perto deste ponto.
class MapCluster {
  const MapCluster({
    required this.latitude,
    required this.longitude,
    required this.count,
    required this.latestConversationId,
    this.city,
    this.country,
    this.bounds,
  });

  final double latitude;
  final double longitude;
  final int count;
  final String latestConversationId;
  final String? city;
  final String? country;

  /// Retângulo com todas as conversas deste círculo (para pedir a lista exata ao tocar).
  final MapBounds? bounds;

  /// «Madrid» (o rótulo por baixo do círculo).
  String get cityLabel => (city?.isNotEmpty ?? false) ? city! : (country ?? '');

  String get label =>
      [city, country].whereType<String>().where((p) => p.isNotEmpty).join(', ');

  factory MapCluster.fromJson(Map<String, dynamic> json) => MapCluster(
        latitude: (json['latitude'] as num).toDouble(),
        longitude: (json['longitude'] as num).toDouble(),
        count: (json['count'] as num).toInt(),
        latestConversationId: json['latestConversationId'] as String,
        city: json['city'] as String?,
        country: json['country'] as String?,
        bounds: json['bounds'] == null
            ? null
            : MapBounds.fromJson(json['bounds'] as Map<String, dynamic>),
      );
}

class MapBounds {
  const MapBounds(this.minLat, this.minLng, this.maxLat, this.maxLng);

  final double minLat;
  final double minLng;
  final double maxLat;
  final double maxLng;

  factory MapBounds.fromJson(Map<String, dynamic> json) => MapBounds(
        (json['minLat'] as num).toDouble(),
        (json['minLng'] as num).toDouble(),
        (json['maxLat'] as num).toDouble(),
        (json['maxLng'] as num).toDouble(),
      );

  Map<String, double> toQuery() =>
      {'minLat': minLat, 'minLng': minLng, 'maxLat': maxLat, 'maxLng': maxLng};
}

class MapStats {
  const MapStats(this.totalConversations, this.totalMessages, this.countries, this.languages);

  final int totalConversations;
  final int totalMessages;
  final List<String> countries;
  final List<String> languages;

  factory MapStats.fromJson(Map<String, dynamic> json) => MapStats(
        (json['totalConversations'] as num).toInt(),
        (json['totalMessages'] as num).toInt(),
        (json['countries'] as List<dynamic>).cast<String>(),
        (json['languages'] as List<dynamic>).cast<String>(),
      );
}

class MapRepository {
  MapRepository(this._dio);

  final Dio _dio;

  Future<List<MapCluster>> clusters({
    required double minLat,
    required double minLng,
    required double maxLat,
    required double maxLng,
    required int zoom,
    String? type,
    String? query,
  }) async {
    try {
      final response = await _dio.get<List<dynamic>>(
        '/map/clusters',
        queryParameters: {
          'minLat': minLat,
          'minLng': minLng,
          'maxLat': maxLat,
          'maxLng': maxLng,
          'zoom': zoom,
          if (type != null) 'type': type,
          if (query != null && query.trim().isNotEmpty) 'q': query.trim(),
        },
      );
      return response.data!.map((e) => MapCluster.fromJson(e as Map<String, dynamic>)).toList();
    } catch (e) {
      throw ApiError.from(e);
    }
  }

  /// As conversas de um círculo do mapa (cartão de baixo).
  Future<List<Conversation>> conversationsIn(MapBounds bounds, {String? type, String? query}) async {
    try {
      final response = await _dio.get<List<dynamic>>(
        '/map/conversations',
        queryParameters: {
          ...bounds.toQuery(),
          if (type != null) 'type': type,
          if (query != null && query.trim().isNotEmpty) 'q': query.trim(),
        },
      );
      return response.data!.map((e) => Conversation.fromJson(e as Map<String, dynamic>)).toList();
    } catch (e) {
      throw ApiError.from(e);
    }
  }

  Future<MapStats> stats() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>('/map/stats');
      return MapStats.fromJson(response.data!);
    } catch (e) {
      throw ApiError.from(e);
    }
  }
}
