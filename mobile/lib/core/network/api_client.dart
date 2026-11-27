import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:intl/intl.dart';

import '../models/models.dart';

/// Émulateur Android : 10.0.2.2. Simulateur iOS : http://localhost:8000.
/// Surcharge : flutter run --dart-define=API_URL=http://192.168.1.10:8000
const apiUrl = String.fromEnvironment('API_URL', defaultValue: 'http://10.0.2.2:8000');

class TokenStore {
  final _s = const FlutterSecureStorage();
  String? access;
  String? refresh;

  Future<void> load() async {
    access = await _s.read(key: 'access');
    refresh = await _s.read(key: 'refresh');
  }

  Future<void> save(String a, String r) async {
    access = a;
    refresh = r;
    await _s.write(key: 'access', value: a);
    await _s.write(key: 'refresh', value: r);
  }

  Future<void> clear() async {
    access = refresh = null;
    await _s.deleteAll();
  }
}

final tokenStoreProvider = Provider((_) => TokenStore());

class Api {
  final TokenStore tokens;
  final void Function() onSignedOut;
  late final Dio dio;
  final Dio _bare = Dio(BaseOptions(baseUrl: apiUrl));

  Api(this.tokens, this.onSignedOut) {
    dio = Dio(BaseOptions(baseUrl: apiUrl, connectTimeout: const Duration(seconds: 10), receiveTimeout: const Duration(seconds: 60)));
    dio.interceptors.add(InterceptorsWrapper(
      onRequest: (o, h) {
        if (tokens.access != null) o.headers['Authorization'] = 'Bearer ${tokens.access}';
        h.next(o);
      },
      onError: (e, h) async {
        final retried = e.requestOptions.extra['retried'] == true;
        if (e.response?.statusCode == 401 && tokens.refresh != null && !retried) {
          try {
            final r = await _bare.post('/auth/refresh', data: {'refresh_token': tokens.refresh});
            await tokens.save(r.data['access_token'], r.data['refresh_token']);
            final o = e.requestOptions..extra['retried'] = true;
            o.headers['Authorization'] = 'Bearer ${tokens.access}';
            return h.resolve(await dio.fetch(o));
          } catch (_) {
            await tokens.clear();
            onSignedOut();
          }
        }
        h.next(e);
      },
    ));
  }

  Future<void> _auth(String path, Map<String, dynamic> body) async {
    final r = await _bare.post(path, data: body);
    await tokens.save(r.data['access_token'], r.data['refresh_token']);
  }

  Future<void> login(String email, String password) => _auth('/auth/login', {'email': email, 'password': password});
  Future<void> register(String email, String password, String name) =>
      _auth('/auth/register', {'email': email, 'password': password, 'name': name});

  Future<Profile> profile() async => Profile.fromJson((await dio.get('/profile')).data);
  Future<Profile> saveProfile(Profile p) async => Profile.fromJson((await dio.put('/profile', data: p.toJson())).data);

  Future<String> createScan(File image) async {
    final form = FormData.fromMap({
      'image': await MultipartFile.fromFile(image.path,
          filename: image.path.split('/').last, contentType: DioMediaType('image', 'jpeg')),
    });
    return (await dio.post('/scans', data: form)).data['id'];
  }

  Future<ScanResult> scan(String id) async => ScanResult.fromJson((await dio.get('/scans/$id')).data);

  Future<ScanResult> correct(String scanId, int itemId, {double? grams, String? foodName}) async => ScanResult.fromJson(
      (await dio.patch('/scans/$scanId/items/$itemId',
              data: {if (grams != null) 'grams': grams, if (foodName != null) 'food_name': foodName}))
          .data);

  Future<List<String>> searchFoods(String q) async =>
      List<String>.from((await dio.get('/scans/foods/search', queryParameters: {'q': q})).data);

  Future<void> saveMeal(String scanId, String type) => dio.post('/meals', data: {'scan_id': scanId, 'meal_type': type});

  Future<DaySummary> summary([DateTime? day]) async => DaySummary.fromJson((await dio.get('/meals/summary',
          queryParameters: {'day': DateFormat('yyyy-MM-dd').format(day ?? DateTime.now())}))
      .data);

  Future<List<Meal>> history() async =>
      ((await dio.get('/meals/history', queryParameters: {'days': 60})).data as List).map((e) => Meal.fromJson(e)).toList();

  Future<Weekly> weekly() async => Weekly.fromJson((await dio.get('/insights/weekly')).data);
}
