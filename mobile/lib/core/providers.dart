import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'models/models.dart';
import 'network/api_client.dart';

/// Notifie go_router quand l'état d'authentification change.
class AuthState extends ChangeNotifier {
  bool ready = false;
  bool signedIn = false;

  void update({required bool isReady, required bool isSignedIn}) {
    ready = isReady;
    signedIn = isSignedIn;
    notifyListeners();
  }
}

final authStateProvider = Provider<AuthState>((ref) {
  final s = AuthState();
  final tokens = ref.read(tokenStoreProvider);
  tokens.load().then((_) => s.update(isReady: true, isSignedIn: tokens.access != null));
  return s;
});

final apiProvider = Provider<Api>((ref) {
  final auth = ref.read(authStateProvider);
  return Api(ref.read(tokenStoreProvider), () => auth.update(isReady: true, isSignedIn: false));
});

void markSignedIn(WidgetRef ref) => ref.read(authStateProvider).update(isReady: true, isSignedIn: true);

Future<void> signOut(WidgetRef ref) async {
  await ref.read(tokenStoreProvider).clear();
  ref.read(authStateProvider).update(isReady: true, isSignedIn: false);
}

final profileProvider = FutureProvider.autoDispose<Profile>((ref) => ref.watch(apiProvider).profile());
final summaryProvider = FutureProvider.autoDispose<DaySummary>((ref) => ref.watch(apiProvider).summary());
final historyProvider = FutureProvider.autoDispose<List<Meal>>((ref) => ref.watch(apiProvider).history());
final weeklyProvider = FutureProvider.autoDispose<Weekly>((ref) => ref.watch(apiProvider).weekly());

/// Suit un scan : interroge l'API jusqu'à "done"/"failed", puis permet les corrections.
class ScanNotifier extends StateNotifier<AsyncValue<ScanResult>> {
  final Api api;
  final String id;
  bool _disposed = false;

  ScanNotifier(this.api, this.id) : super(const AsyncLoading()) {
    _poll();
  }

  Future<void> _poll() async {
    for (var i = 0; i < 40 && !_disposed; i++) {
      try {
        final r = await api.scan(id);
        if (_disposed) return;
        state = AsyncData(r);
        if (r.isDone || r.isFailed) return;
      } catch (e, st) {
        if (!_disposed) state = AsyncError(e, st);
        return;
      }
      await Future.delayed(const Duration(milliseconds: 1500));
    }
  }

  Future<void> correct(int itemId, {double? grams, String? foodName}) async {
    state = AsyncData(await api.correct(id, itemId, grams: grams, foodName: foodName));
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

final scanProvider = StateNotifierProvider.autoDispose.family<ScanNotifier, AsyncValue<ScanResult>, String>(
    (ref, id) => ScanNotifier(ref.watch(apiProvider), id));
