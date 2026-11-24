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
          latitude: -7.2891,
          longitude: 112.7344,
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
// 2. State Profil & Autentikasi (POST /auth/login, /auth/register & PUT /auth/preferences)
// ---------------------------------------------------------------------------
class UserProfileState {
  final String? id;
  final String name;
  final String email;
  final StringList favoriteSports;
  final String level;
  final bool isAuthenticated;

  UserProfileState({
    this.id,
    required this.name,
    this.email = '',
    required this.favoriteSports,
    required this.level,
    this.isAuthenticated = false,
  });

  UserProfileState copyWith({
    String? id,
    String? name,
    String? email,
    StringList? favoriteSports,
    String? level,
    bool? isAuthenticated,
  }) {
    return UserProfileState(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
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
          favoriteSports: ['Futsal', 'Badminton'],
          level: 'Menengah',
          isAuthenticated: false,
        ));

  void _applyUserResponse(Map<String, dynamic> data) {
    final user = Map<String, dynamic>.from(data['user'] as Map);
    final sportsRaw = user['favorite_sports'] as List?;
    state = UserProfileState(
      id: user['id']?.toString(),
      name: (user['fullname'] as String?) ?? state.name,
      email: (user['email'] as String?) ?? state.email,
      favoriteSports: sportsRaw != null
          ? sportsRaw.map((e) => e.toString()).toList()
          : state.favoriteSports,
      level: (user['skill_level'] as String?) ?? state.level,
      isAuthenticated: true,
    );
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
      if (e is DioException && e.response?.data is Map && e.response?.data['message'] != null) {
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
  }) async {
    try {
      final response = await ApiClient.dio.post('/auth/register', data: {
        'fullname': fullname,
        'email': email,
        'password': password,
        'favoriteSports': favoriteSports,
        'skillLevel': skillLevel,
      });

      final token = response.data['token'] as String?;
      if (token != null) {
        await ApiClient.saveToken(token);
      }
      _applyUserResponse(Map<String, dynamic>.from(response.data as Map));
      return null;
    } catch (e) {
      if (e is DioException && e.response?.data is Map && e.response?.data['message'] != null) {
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
      final list = response.data['data'] as List;
      state = list.map((e) => Map<String, dynamic>.from(e as Map)).toList();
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
      state = list.map((e) => Map<String, dynamic>.from(e as Map)).toList();
    } catch (_) {}
  }

  Future<void> addCommunity(DataMap newCommunity) async {
    try {
      final response = await ApiClient.dio.post('/communities', data: newCommunity);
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
// 5. State Daftar Booking / E-Tiket dari PostgreSQL (GET & POST /bookings)
// ---------------------------------------------------------------------------
class BookingNotifier extends StateNotifier<DataMapList> {
  final String? userId;

  BookingNotifier(this.userId) : super([]) {
    if (userId != null) {
      fetchBookings();
    }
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
      final list = response.data['data'] as List;
      state = list.map((e) => Map<String, dynamic>.from(e as Map)).toList();
    } catch (_) {}
  }

  Future<DataMap> addBooking(DataMap newBooking) async {
    final payload = {
      ...newBooking,
      'userId': userId,
    };
    try {
      final response = await ApiClient.dio.post('/bookings', data: payload);
      final saved = Map<String, dynamic>.from(response.data['data'] as Map);
      state = [saved, ...state];
      return saved;
    } catch (_) {
      state = [payload, ...state];
      return payload;
    }
  }
}

final bookingListProvider =
    StateNotifierProvider<BookingNotifier, DataMapList>((ref) {
  final userId = ref.watch(userProfileProvider.select((u) => u.id));
  return BookingNotifier(userId);
});

// ---------------------------------------------------------------------------
// 6. State Papan Tantangan dari PostgreSQL (GET & POST /challenges)
// ---------------------------------------------------------------------------
class ChallengeNotifier extends StateNotifier<DataMapList> {
  ChallengeNotifier() : super([]) {
    fetchChallenges();
  }

  Future<void> fetchChallenges() async {
    try {
      final response = await ApiClient.dio.get('/challenges');
      final list = response.data['data'] as List;
      state = list.map((e) => Map<String, dynamic>.from(e as Map)).toList();
    } catch (_) {}
  }

  Future<void> addChallenge(DataMap item) async {
    try {
      final response = await ApiClient.dio.post('/challenges', data: item);
      final saved = Map<String, dynamic>.from(response.data['data'] as Map);
      state = [saved, ...state];
    } catch (_) {
      state = [item, ...state];
    }
  }
}

final challengeListProvider =
    StateNotifierProvider<ChallengeNotifier, DataMapList>((ref) {
  return ChallengeNotifier();
});