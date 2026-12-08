import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../network/api_client.dart';
import '../services/location_service.dart';

typedef StringList = List<String>;
typedef DataMap = Map<String, dynamic>;
typedef DataMapList = List<DataMap>;

// ---------------------------------------------------------------------------
// 1. State Lokasi GPS Pengguna
// ---------------------------------------------------------------------------
class LocationNotifier extends StateNotifier<UserLocationData> {
  LocationNotifier()
      : super(UserLocationData(
          latitude: 0.0,
          longitude: 0.0,
          cityName: 'Mendeteksi lokasi...',
          isGpsActive: false,
        )) {
    refreshLocation();
  }

  Future<void> refreshLocation() async {
    final loc = await LocationService.getCurrentLocation();
    state = loc;
  }
}

final locationProvider =
    StateNotifierProvider<LocationNotifier, UserLocationData>((ref) {
  return LocationNotifier();
});

// ---------------------------------------------------------------------------
// 2. State Profil & Autentikasi
// ---------------------------------------------------------------------------
class UserProfileState {
  final String? id;
  final String name;
  final String email;
  final String role;
  final StringList favoriteSports;
  final String level;
  final bool isAuthenticated;

  UserProfileState({
    this.id,
    required this.name,
    this.email = '',
    this.role = 'player',
    required this.favoriteSports,
    required this.level,
    this.isAuthenticated = false,
  });

  UserProfileState copyWith({
    String? id,
    String? name,
    String? email,
    String? role,
    StringList? favoriteSports,
    String? level,
    bool? isAuthenticated,
  }) {
    return UserProfileState(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      role: role ?? this.role,
      favoriteSports: favoriteSports ?? this.favoriteSports,
      level: level ?? this.level,
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
    );
  }
}

class UserProfileNotifier extends StateNotifier<UserProfileState> {
  UserProfileNotifier()
      : super(UserProfileState(
          name: '',
          role: 'player',
          favoriteSports: ['Futsal', 'Badminton'],
          level: 'Menengah',
          isAuthenticated: false,
        )) {
    restoreSession();
  }

  void _applyUserResponse(Map<String, dynamic> data) {
    final user = Map<String, dynamic>.from(data['user'] as Map);
    final sportsRaw = (user['favoriteSports'] ?? user['favorite_sports']) as List?;
    state = UserProfileState(
      id: user['id']?.toString(),
      name: (user['fullname'] as String?) ?? state.name,
      email: (user['email'] as String?) ?? state.email,
      role: (user['role'] as String?) ?? 'player',
      favoriteSports: sportsRaw != null
          ? sportsRaw.map((e) => e.toString()).toList()
          : state.favoriteSports,
      level: ((user['skillLevel'] ?? user['skill_level']) as String?) ?? state.level,
      isAuthenticated: true,
    );
  }

  Future<void> restoreSession() async {
    try {
      final token = await ApiClient.getToken();
      if (token == null || token.isEmpty) return;

      final response = await ApiClient.dio.get('/auth/me');
      _applyUserResponse(Map<String, dynamic>.from(response.data as Map));
    } catch (_) {
      await ApiClient.clearToken();
    }
  }

  Future<void> loginUser({String? phone, String? email, String? fullname}) async {
    try {
      final response = await ApiClient.dio.post('/auth/login', data: {
        'phone': phone,
        'email': email,
        'fullname': fullname ?? state.name,
        'favoriteSports': state.favoriteSports,
        'skillLevel': state.level,
      });

      final token = response.data['token'] as String?;
      if (token != null) {
        await ApiClient.saveToken(token);
      }
      _applyUserResponse(Map<String, dynamic>.from(response.data as Map));
    } catch (_) {}
  }

  Future<String?> loginWithEmail(String email, String password) async {
    try {
      final response = await ApiClient.dio.post('/auth/login', data: {
        'email': email,
        'password': password,
      });

      final token = response.data['token'] as String?;
      if (token != null) {
        await ApiClient.saveToken(token);
      }
      _applyUserResponse(Map<String, dynamic>.from(response.data as Map));
      return null;
    } catch (e) {
      if (e is DioException &&
          e.response?.data is Map &&
          e.response?.data['message'] != null) {
        return e.response!.data['message'].toString();
      }
      return 'Gagal masuk. Periksa koneksi ke server.';
    }
  }

  Future<String?> registerUser({
    required String fullname,
    required String email,
    required String password,
    required StringList favoriteSports,
    required String skillLevel,
    String role = 'player',
  }) async {
    try {
      final response = await ApiClient.dio.post('/auth/register', data: {
        'fullname': fullname,
        'email': email,
        'password': password,
        'favoriteSports': favoriteSports,
        'skillLevel': skillLevel,
        'role': role,
      });

      final token = response.data['token'] as String?;
      if (token != null) {
        await ApiClient.saveToken(token);
      }
      _applyUserResponse(Map<String, dynamic>.from(response.data as Map));
      return null;
    } catch (e) {
      if (e is DioException &&
          e.response?.data is Map &&
          e.response?.data['message'] != null) {
        return e.response!.data['message'].toString();
      }
      return 'Gagal mendaftar akun. Periksa koneksi ke server.';
    }
  }

  Future<void> logout() async {
    await ApiClient.clearToken();
    state = UserProfileState(
      id: null,
      name: '',
      email: '',
      role: 'player',
      favoriteSports: ['Futsal'],
      level: 'Menengah',
      isAuthenticated: false,
    );
  }

  Future<void> updatePreferences(StringList sports, String level) async {
    state = state.copyWith(favoriteSports: sports, level: level);
    if (state.id != null) {
      try {
        await ApiClient.dio.put('/auth/preferences', data: {
          'userId': state.id,
          'favoriteSports': sports,
          'skillLevel': level,
        });
      } catch (_) {}
    }
  }
}

final userProfileProvider =
    StateNotifierProvider<UserProfileNotifier, UserProfileState>((ref) {
  return UserProfileNotifier();
});

// ---------------------------------------------------------------------------
// 3. State Daftar Venue dari PostgreSQL (GET /venues)
// ---------------------------------------------------------------------------
class VenueNotifier extends StateNotifier<DataMapList> {
  VenueNotifier() : super([]) {
    fetchVenues();
  }

  Future<void> fetchVenues() async {
    try {
      final response = await ApiClient.dio.get('/venues');
      final list = (response.data['data'] ?? response.data['venues']) as List;
      state = list.map((e) {
        final raw = Map<String, dynamic>.from(e as Map);
        return {
          ...raw,
          'id': (raw['id'] ?? '').toString(),
          'name': (raw['name'] ?? '').toString(),
          'sport': (raw['sport'] ?? '').toString(),
          'city': (raw['city'] ?? '').toString(),
          'address': (raw['address'] ?? '').toString(),
          'hours': (raw['hours'] ?? '08:00 - 23:00 WIB').toString(),
          'rating': (raw['rating'] ?? '-').toString(),
          'price': (raw['price'] as num?)?.toInt() ?? 0,
          'lat': (raw['lat'] as num?)?.toDouble() ?? 0.0,
          'lng': (raw['lng'] as num?)?.toDouble() ?? 0.0,
          'courtName':
              (raw['courtName'] ?? raw['court_name'] ?? 'Lapangan Utama')
                  .toString(),
          'bookedSlots':
              (raw['bookedSlots'] ?? raw['booked_slots'] ?? []) as List,
          'equipments': (raw['equipments'] ?? []) as List,
        };
      }).toList();
    } catch (_) {}
  }
}

final rawVenuesProvider =
    StateNotifierProvider<VenueNotifier, DataMapList>((ref) {
  return VenueNotifier();
});

final nearbyVenuesProvider = Provider<DataMapList>((ref) {
  final userLoc = ref.watch(locationProvider);
  final venues = ref.watch(rawVenuesProvider);

  final withDistance = venues.map((v) {
    final dist = LocationService.calculateDistanceKm(
      userLoc.latitude,
      userLoc.longitude,
      (v['lat'] as num).toDouble(),
      (v['lng'] as num).toDouble(),
    );
    return {
      ...v,
      'distanceKm': dist,
    };
  }).toList();

  withDistance.sort(
    (a, b) => (a['distanceKm'] as double).compareTo(b['distanceKm'] as double),
  );
  return withDistance;
});

// ---------------------------------------------------------------------------
// 4. State Komunitas Radar dari PostgreSQL (GET & POST /communities)
// ---------------------------------------------------------------------------
class CommunityNotifier extends StateNotifier<DataMapList> {
  CommunityNotifier() : super([]) {
    fetchCommunities();
  }

  Future<void> fetchCommunities() async {
    try {
      final response = await ApiClient.dio.get('/communities');
      final list = response.data['data'] as List;
      state = list.map((e) {
        final raw = Map<String, dynamic>.from(e as Map);
        return {
          ...raw,
          'id': (raw['id'] ?? '').toString(),
          'name': (raw['name'] ?? '').toString(),
          'sport': (raw['sport'] ?? '').toString(),
          'schedule': (raw['schedule'] ?? '').toString(),
          'members': (raw['members'] as num?)?.toInt() ?? 1,
          'lat': (raw['lat'] as num?)?.toDouble() ?? 0.0,
          'lng': (raw['lng'] as num?)?.toDouble() ?? 0.0,
        };
      }).toList();
    } catch (_) {}
  }

  Future<void> addCommunity(DataMap newCommunity) async {
    try {
      final response =
          await ApiClient.dio.post('/communities', data: newCommunity);
      final saved = Map<String, dynamic>.from(response.data['data'] as Map);
      state = [saved, ...state];
    } catch (_) {
      state = [newCommunity, ...state];
    }
  }
}

final communityListProvider =
    StateNotifierProvider<CommunityNotifier, DataMapList>((ref) {
  return CommunityNotifier();
});

final nearbyCommunitiesProvider = Provider<DataMapList>((ref) {
  final userLoc = ref.watch(locationProvider);
  final all = ref.watch(communityListProvider);

  return all
      .map((c) {
        final dist = LocationService.calculateDistanceKm(
          userLoc.latitude,
          userLoc.longitude,
          (c['lat'] as num).toDouble(),
          (c['lng'] as num).toDouble(),
        );
        return {...c, 'distanceKm': dist};
      })
      .where((c) => (c['distanceKm'] as double) <= 3.0)
      .toList();
});

// ---------------------------------------------------------------------------
// 5. State Daftar Booking / E-Tiket dari PostgreSQL
// ---------------------------------------------------------------------------
class BookingNotifier extends StateNotifier<DataMapList> {
  final String? userId;

  BookingNotifier(this.userId) : super([]) {
    if (userId != null) {
      fetchBookings();
    }
  }

  DataMap _normalizeBooking(Map<String, dynamic> raw) {
    return {
      ...raw,
      'id': (raw['id'] ?? '').toString(),
      'bookingCode':
          (raw['bookingCode'] ?? raw['booking_code'] ?? '').toString(),
      'venueName': (raw['venueName'] ?? raw['venue_name'] ?? '').toString(),
      'courtName': (raw['courtName'] ?? raw['court_name'] ?? '').toString(),
      'dateText': (raw['dateText'] ?? raw['date_text'] ?? '').toString(),
      'timeSlot': (raw['timeSlot'] ?? raw['time_slot'] ?? '').toString(),
      'rentedEquipments': (raw['rentedEquipments'] ??
          raw['rented_equipments'] ??
          []) as List,
      'totalPaid': (raw['totalPaid'] ?? raw['total_paid'] ?? 0) as int,
      'status': (raw['status'] ?? 'booked').toString(),
    };
  }

  Future<void> fetchBookings() async {
    if (userId == null) {
      state = [];
      return;
    }
    try {
      final response = await ApiClient.dio.get(
        '/bookings',
        queryParameters: {'userId': userId},
      );
      final list = (response.data['data'] ?? response.data['bookings']) as List;
      state = list
          .map((e) => _normalizeBooking(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (_) {}
  }

  Future<DataMap> addBooking(DataMap newBooking) async {
    final payload = {
      ...newBooking,
      'userId': userId,
    };
    try {
      final response = await ApiClient.dio.post('/bookings', data: payload);
      final saved = _normalizeBooking(
          Map<String, dynamic>.from((response.data['data'] ?? response.data['booking']) as Map));
      state = [saved, ...state];
      return saved;
    } on DioException catch (e) {
      if (e.response?.statusCode == 409) {
        final msg = e.response?.data['message']?.toString() ??
            'Jadwal sudah dipesan pemain lain.';
        throw Exception(msg);
      }
      final fallback = _normalizeBooking(payload);
      state = [fallback, ...state];
      return fallback;
    }
  }

  Future<String?> checkInBooking(String bookingId) async {
    try {
      final response = await ApiClient.dio.patch(
        '/bookings/$bookingId/checkin',
        data: {'userId': userId},
      );
      final updated = _normalizeBooking(
          Map<String, dynamic>.from((response.data['data'] ?? response.data['booking']) as Map));
      state = [
        for (final b in state)
          if (b['id'] == bookingId) updated else b,
      ];
      return null;
    } on DioException catch (e) {
      return e.response?.data['message']?.toString() ?? 'Gagal check-in tiket';
    }
  }

  Future<String?> cancelBooking(String bookingId) async {
    try {
      final response = await ApiClient.dio.patch(
        '/bookings/$bookingId/cancel',
        data: {'userId': userId},
      );
      final updated = _normalizeBooking(
          Map<String, dynamic>.from((response.data['data'] ?? response.data['booking']) as Map));
      state = [
        for (final b in state)
          if (b['id'] == bookingId) updated else b,
      ];
      return null;
    } on DioException catch (e) {
      return e.response?.data['message']?.toString() ??
          'Gagal membatalkan booking';
    }
  }
}

final bookingListProvider =
    StateNotifierProvider<BookingNotifier, DataMapList>((ref) {
  final userId = ref.watch(userProfileProvider.select((u) => u.id));
  return BookingNotifier(userId);
});

// ---------------------------------------------------------------------------
// 6. State Papan Tantangan & Mabar dari PostgreSQL
// ---------------------------------------------------------------------------
class ChallengeNotifier extends StateNotifier<DataMapList> {
  ChallengeNotifier() : super([]) {
    fetchChallenges();
  }

  DataMap _normalizeChallenge(Map<String, dynamic> raw) {
    final isOpponent =
        (raw['isOpponent'] ?? raw['is_opponent'] ?? true) as bool;
    final rawParticipants = (raw['participants'] as List?) ?? [];
    final participants = rawParticipants
        .map((p) => Map<String, dynamic>.from(p as Map))
        .toList();

    return {
      ...raw,
      'id': (raw['id'] ?? '').toString(),
      'userId': (raw['userId'] ?? raw['user_id'])?.toString(),
      'isOpponent': isOpponent,
      'schedule': (raw['schedule'] ?? '').toString(),
      'title': (raw['title'] ?? '').toString(),
      'sport': (raw['sport'] ?? '').toString(),
      'venue': (raw['venue'] ?? '').toString(),
      'level': (raw['level'] ?? 'Menengah').toString(),
      'note': (raw['note'] ?? '').toString(),
      'status': (raw['status'] ?? 'open').toString(),
      'acceptedBy': raw['acceptedBy'] ?? raw['accepted_by'],
      'acceptedById':
          (raw['acceptedById'] ?? raw['accepted_by_id'])?.toString(),
      'maxPlayers': (raw['maxPlayers'] ?? raw['max_players'] ?? (isOpponent ? 2 : 4)) as int,
      'participants': participants,
    };
  }

  Future<void> fetchChallenges() async {
    try {
      final response = await ApiClient.dio.get('/challenges');
      final list = response.data['data'] as List;
      state = list
          .map((e) => _normalizeChallenge(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (_) {}
  }

  Future<void> addChallenge(DataMap item) async {
    try {
      final response = await ApiClient.dio.post('/challenges', data: item);
      final saved = _normalizeChallenge(
          Map<String, dynamic>.from(response.data['data'] as Map));
      state = [saved, ...state];
    } catch (_) {
      state = [_normalizeChallenge(item), ...state];
    }
  }

  Future<String?> acceptChallenge(
    String id,
    String challengerName, {
    String? challengerId,
  }) async {
    try {
      final response = await ApiClient.dio.patch(
        '/challenges/$id/accept',
        data: {
          'challengerId': challengerId,
          'challengerName': challengerName,
        },
      );
      final updated = _normalizeChallenge(
          Map<String, dynamic>.from(response.data['data'] as Map));
      state = [
        for (final c in state)
          if (c['id'] == id) updated else c,
      ];
      return null;
    } on DioException catch (e) {
      await fetchChallenges();
      if (e.response?.data is Map && e.response?.data['message'] != null) {
        return e.response!.data['message'].toString();
      }
      return 'Gagal memproses permintaan';
    }
  }

  Future<String?> deleteChallenge(String id, {String? userId}) async {
    try {
      await ApiClient.dio.delete(
        '/challenges/$id',
        data: {'userId': userId},
      );
      state = state.where((c) => c['id'] != id).toList();
      return null;
    } on DioException catch (e) {
      return e.response?.data['message']?.toString() ??
          'Gagal membatalkan postingan';
    }
  }
}

final challengeListProvider =
    StateNotifierProvider<ChallengeNotifier, DataMapList>((ref) {
  return ChallengeNotifier();
});

// ---------------------------------------------------------------------------
// 7. Provider Notifikasi In-App Otomatis (Tantangan Diterima & Jadwal Aktif)
// ---------------------------------------------------------------------------
final appNotificationsProvider = Provider<DataMapList>((ref) {
  final user = ref.watch(userProfileProvider);
  final challenges = ref.watch(challengeListProvider);
  final bookings = ref.watch(bookingListProvider);

  final items = <DataMap>[];

  for (final c in challenges) {
    final isOpponent = c['isOpponent'] as bool;
    final isMatched = c['status'] == 'matched';
    final creatorId = c['userId']?.toString();
    final acceptedById = c['acceptedById']?.toString();
    final acceptedBy = (c['acceptedBy'] ?? '').toString();
    final participants = (c['participants'] as List?) ?? [];

    if (isOpponent && isMatched && user.id != null) {
      if (creatorId == user.id) {
        items.add({
          'type': 'challenge',
          'title': 'Tantangan Sparring Diterima!',
          'subtitle': '$acceptedBy siap melawan ${c['title']} (${c['schedule']})',
          'challenge': c,
        });
      } else if (acceptedById == user.id) {
        items.add({
          'type': 'challenge',
          'title': 'Jadwal Sparring Terkunci',
          'subtitle': 'Kamu melawan ${c['title']} · ${c['venue']}',
          'challenge': c,
        });
      }
    } else if (!isOpponent && user.id != null) {
      final isMember = creatorId == user.id ||
          participants.any((p) => (p as Map)['id']?.toString() == user.id);
      if (isMember && participants.length > 1) {
        items.add({
          'type': 'challenge',
          'title': 'Sesi Mabar ${c['sport']}',
          'subtitle':
              '${participants.length}/${c['maxPlayers']} pemain bergabung di ${c['title']}',
          'challenge': c,
        });
      }
    }
  }

  for (final b in bookings) {
    if (b['status'] == 'booked') {
      items.add({
        'type': 'booking',
        'title': 'E-Tiket Siap Check-In',
        'subtitle': '${b['venueName']} · ${b['dateText']} (${b['timeSlot']})',
        'booking': b,
      });
    }
  }

  return items;
});