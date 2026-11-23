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
// 2. State Profil & Autentikasi (POST /auth/login & PUT /auth/preferences)
// ---------------------------------------------------------------------------
class UserProfileState {
  final String? id;
  final String name;
  final StringList favoriteSports;
  final String level;

  UserProfileState({
    this.id,
    required this.name,
    required this.favoriteSports,
    required this.level,
  });

  UserProfileState copyWith({
    String? id,
    String? name,
    StringList? favoriteSports,
    String? level,
  }) {
    return UserProfileState(
      id: id ?? this.id,
      name: name ?? this.name,
      favoriteSports: favoriteSports ?? this.favoriteSports,
      level: level ?? this.level,
    );
  }
}

class UserProfileNotifier extends StateNotifier<UserProfileState> {
  UserProfileNotifier()
      : super(UserProfileState(
          name: 'Raka Pratama',
          favoriteSports: ['Futsal', 'Badminton'],
          level: 'Menengah',
        ));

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
      final user = Map<String, dynamic>.from(response.data['user'] as Map);

      if (token != null) {
        await ApiClient.saveToken(token);
      }

      final sportsRaw = user['favorite_sports'] as List?;
      state = UserProfileState(
        id: user['id'] as String?,
        name: (user['fullname'] as String?) ?? state.name,
        favoriteSports: sportsRaw != null
            ? sportsRaw.map((e) => e.toString()).toList()
            : state.favoriteSports,
        level: (user['skill_level'] as String?) ?? state.level,
      );
    } catch (_) {}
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
  BookingNotifier() : super([]) {
    fetchBookings();
  }

  Future<void> fetchBookings() async {
    try {
      final response = await ApiClient.dio.get('/bookings');
      final list = response.data['data'] as List;
      state = list.map((e) => Map<String, dynamic>.from(e as Map)).toList();
    } catch (_) {}
  }

  Future<DataMap> addBooking(DataMap newBooking) async {
    try {
      final response = await ApiClient.dio.post('/bookings', data: newBooking);
      final saved = Map<String, dynamic>.from(response.data['data'] as Map);
      state = [saved, ...state];
      return saved;
    } catch (_) {
      state = [newBooking, ...state];
      return newBooking;
    }
  }
}

final bookingListProvider =
    StateNotifierProvider<BookingNotifier, DataMapList>((ref) {
  return BookingNotifier();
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