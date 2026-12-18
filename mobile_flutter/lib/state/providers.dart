import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/i18n/app_localizations.dart';
import '../core/network/api_client.dart';
import '../core/network/api_service.dart';
import '../core/storage/local_store.dart';
import '../core/utils/json_utils.dart';

final apiProvider = Provider<ApiService>((ref) => ApiService(api));

Map<String, dynamic> normalizeGrowth(Map<String, dynamic> raw) {
  final stats = mapOf(raw['stats']);
  return {
    ...raw,
    'points_balance': intOf(raw['points_balance']),
    'level': intOf(raw['level'], 1),
    'display_level': intOf(raw['display_level'], intOf(raw['level'], 1)),
    'display_title_id': raw['display_title_id'],
    'outfit_count': intOf(stats['outfit_count'], intOf(raw['outfit_count'])),
    'share_count': intOf(stats['share_count'], intOf(raw['share_count'])),
    'total_likes': intOf(stats['total_likes'], intOf(raw['total_likes'])),
    'reuse_count': intOf(stats['reuse_count'], intOf(raw['reuse_count'])),
    'total_spend_fen': intOf(stats['total_spend_fen'], intOf(raw['total_spend_fen'])),
  };
}

/// 衣柜点击「带去试衣间」时预选单品；画布模式跨页面保留开关。
final fittingSeedProvider = StateProvider<Set<String>>((ref) => <String>{});
final fittingModeProvider = StateProvider<bool>((ref) => false);

// ---------------------------------------------------------------- 设置 / 主题

class SettingsState {
  const SettingsState({
    required this.dark,
    required this.accentIndex,
    required this.localeCode,
  });

  final bool dark;
  final int accentIndex;
  final String localeCode;

  AppLocale? get locale => localeCode.isEmpty ? null : AppLocaleX.fromCode(localeCode);

  SettingsState copyWith({bool? dark, int? accentIndex, String? localeCode}) => SettingsState(
        dark: dark ?? this.dark,
        accentIndex: accentIndex ?? this.accentIndex,
        localeCode: localeCode ?? this.localeCode,
      );

  static SettingsState initial() => SettingsState(
        dark: LocalStore.themeModeIndex == 0,
        accentIndex: LocalStore.accentIndex,
        localeCode: LocalStore.localeCode,
      );
}

class SettingsController extends StateNotifier<SettingsState> {
  SettingsController() : super(SettingsState.initial());

  void toggleDark(bool value) {
    LocalStore.themeModeIndex = value ? 0 : 1;
    state = state.copyWith(dark: value);
  }

  void setAccent(int index) {
    LocalStore.accentIndex = index;
    state = state.copyWith(accentIndex: index);
  }

  void setLocale(String code) {
    LocalStore.localeCode = code;
    state = state.copyWith(localeCode: code);
  }
}

final settingsProvider = StateNotifierProvider<SettingsController, SettingsState>(
  (ref) => SettingsController(),
);

// ---------------------------------------------------------------- 认证

class AuthState {
  const AuthState({
    this.ready = false,
    this.token = '',
    this.user,
    this.growth,
    this.error,
  });

  final bool ready;
  final String token;
  final Map<String, dynamic>? user;
  final Map<String, dynamic>? growth;
  final String? error;

  bool get signedIn => token.isNotEmpty && user != null;
  String get userId => strOf(user?['id']);
  String get nickname => strOf(user?['nickname'], 'VESTIA');
  String get avatarUrl => strOf(user?['avatar_url']);
  String get tier => strOf(user?['plan_tier'], 'free').toLowerCase();

  AuthState copyWith({
    bool? ready,
    String? token,
    Map<String, dynamic>? user,
    Map<String, dynamic>? growth,
    String? error,
    bool clearError = false,
  }) =>
      AuthState(
        ready: ready ?? this.ready,
        token: token ?? this.token,
        user: user ?? this.user,
        growth: growth ?? this.growth,
        error: clearError ? null : (error ?? this.error),
      );
}

class AuthController extends StateNotifier<AuthState> {
  AuthController(this._api) : super(const AuthState()) {
    _restoreCached();
  }

  final ApiService _api;

  /// 冷启动先恢复本地登录态，再后台静默刷新用户资料。
  void _restoreCached() {
    final token = LocalStore.token ?? '';
    if (token.isEmpty) {
      state = const AuthState(ready: true);
      return;
    }
    final cached = LocalStore.userJson ?? _fallbackUser();
    state = AuthState(ready: true, token: token, user: cached);
    unawaited(_refreshSession(token));
  }

  Map<String, dynamic>? _fallbackUser() {
    if (LocalStore.userId.isEmpty) return null;
    return {
      'id': LocalStore.userId,
      'nickname': LocalStore.nickname,
      'avatar_url': LocalStore.avatarUrl,
      'plan_tier': 'free',
    };
  }

  Future<void> _refreshSession(String token) async {
    try {
      final data = await _api.me();
      if (state.token != token) return;
      final user = mapOf(data['user']);
      LocalStore.userJson = user;
      state = AuthState(ready: true, token: token, user: user);
      await _loadGrowth();
    } catch (error) {
      if (error is ApiException && error.status == 401) {
        await LocalStore.clearAuth();
        if (state.token == token) state = const AuthState(ready: true);
      }
      // 网络失败时保留本地快照，避免冷启动闪回登录页
    }
  }

  Future<void> loginEmail({
    required String email,
    required String code,
    required bool agreed,
    required Map<String, String> versions,
    String? inviteCode,
  }) async {
    final data = await _api.emailLogin(
      email: email,
      code: code,
      agreed: agreed,
      versions: versions,
      inviteCode: inviteCode,
    );
    await _applyLogin(data);
  }

  Future<void> loginSocial({
    required String provider,
    required String identityToken,
    required bool agreed,
    required Map<String, String> versions,
    String? email,
    String? inviteCode,
  }) async {
    final data = await _api.socialLogin(
      provider: provider,
      identityToken: identityToken,
      agreed: agreed,
      versions: versions,
      email: email,
      inviteCode: inviteCode,
    );
    await _applyLogin(data);
  }

  Future<void> _applyLogin(Map<String, dynamic> data) async {
    final token = strOf(data['token']);
    final user = mapOf(data['user']);
    LocalStore.token = token;
    LocalStore.userId = strOf(user['id']);
    LocalStore.nickname = strOf(user['nickname']);
    LocalStore.avatarUrl = strOf(user['avatar_url']);
    LocalStore.userJson = user;
    LocalStore.agreed = true;
    state = AuthState(ready: true, token: token, user: user);
    await refresh();
  }

  Future<void> _loadGrowth() async {
    try {
      final growth = await _api.growth();
      state = state.copyWith(growth: normalizeGrowth(growth));
    } catch (_) {
      // 成长数据失败不阻断登录，保留上一份缓存
    }
  }

  Future<void> refresh() async {
    if (state.token.isEmpty) return;
    try {
      final data = await _api.me();
      final user = mapOf(data['user']);
      LocalStore.userJson = user;
      state = state.copyWith(user: user);
      await _loadGrowth();
    } catch (_) {
      // 保持旧状态，避免网络抖动导致页面闪断
    }
  }

  Future<void> logout() async {
    await LocalStore.clearAuth();
    state = const AuthState(ready: true);
  }

  Future<void> deleteAccount() async {
    await _api.deleteAccount();
    await LocalStore.clearAuth();
    state = const AuthState(ready: true);
  }

  void applyUser(Map<String, dynamic> user) {
    LocalStore.nickname = strOf(user['nickname']);
    LocalStore.avatarUrl = strOf(user['avatar_url']);
    LocalStore.userJson = user;
    state = state.copyWith(user: user);
  }

  void applyGrowth(Map<String, dynamic> growth) {
    state = state.copyWith(growth: growth);
  }

  void expire() {
    unawaited(LocalStore.clearAuth());
    state = const AuthState(ready: true);
  }
}

final authProvider = StateNotifierProvider<AuthController, AuthState>(
  (ref) => AuthController(ref.watch(apiProvider)),
);

// ---------------------------------------------------------------- 启动配置

class BootstrapController extends StateNotifier<AsyncValue<Map<String, dynamic>>> {
  BootstrapController(this._api) : super(const AsyncValue.loading()) {
    final cached = LocalStore.bootstrapCache;
    if (cached != null) state = AsyncValue.data(cached);
    unawaited(refresh());
  }

  final ApiService _api;
  bool _loading = false;

  Future<void> refresh() async {
    if (_loading) return;
    _loading = true;
    try {
      final data = await _api.bootstrap();
      LocalStore.bootstrapCache = data;
      state = AsyncValue.data(data);
    } catch (error, stack) {
      if (!state.hasValue) state = AsyncValue.error(error, stack);
    } finally {
      _loading = false;
    }
  }
}

final bootstrapProvider =
    StateNotifierProvider<BootstrapController, AsyncValue<Map<String, dynamic>>>(
  (ref) => BootstrapController(ref.watch(apiProvider)),
);

/// 合规协议全文按需拉取，避免启动接口内嵌大文本。
final legalDocumentsProvider = FutureProvider.family<Map<String, dynamic>, String>(
  (ref, type) => ref.watch(apiProvider).legalDocuments(type: type),
);

/// 首页天气 + 推荐穿搭（当前后端返回结构化占位数据，后续零前端改动接入真实数据）。
final weatherProvider = FutureProvider<Map<String, dynamic>>(
  (ref) => ref.watch(apiProvider).homeWeather(),
);

// ---------------------------------------------------------------- 衣柜市场

class MarketState {
  const MarketState({
    this.loading = false,
    this.items = const [],
    this.error,
    this.keyword = '',
    this.category = 'all',
    this.sourceType = 'all',
    this.hasMore = true,
  });

  final bool loading;
  final List<Map<String, dynamic>> items;
  final String? error;
  final String keyword;
  final String category;
  final String sourceType;
  final bool hasMore;

  MarketState copyWith({
    bool? loading,
    List<Map<String, dynamic>>? items,
    String? error,
    String? keyword,
    String? category,
    String? sourceType,
    bool? hasMore,
    bool clearError = false,
  }) =>
      MarketState(
        loading: loading ?? this.loading,
        items: items ?? this.items,
        error: clearError ? null : (error ?? this.error),
        keyword: keyword ?? this.keyword,
        category: category ?? this.category,
        sourceType: sourceType ?? this.sourceType,
        hasMore: hasMore ?? this.hasMore,
      );
}

class MarketController extends StateNotifier<MarketState> {
  MarketController(this._api) : super(const MarketState());
  final ApiService _api;

  Future<void> load({bool refresh = true, String? keyword, String? category, String? sourceType}) async {
    final nextKeyword = keyword ?? state.keyword;
    final nextCategory = category ?? state.category;
    final nextSource = sourceType ?? state.sourceType;
    state = state.copyWith(
      loading: true,
      keyword: nextKeyword,
      category: nextCategory,
      sourceType: nextSource,
      clearError: true,
    );
    try {
      final data = await _api.marketGarments(
        keyword: nextKeyword.isEmpty ? null : nextKeyword,
        category: nextCategory == 'all' ? null : nextCategory,
        sourceType: nextSource == 'all' ? null : nextSource,
        pageSize: 30,
      );
      final items = listOfMaps(data['items']);
      state = state.copyWith(loading: false, items: items, hasMore: items.length >= 20);
    } catch (error) {
      state = state.copyWith(loading: false, error: ApiClient.toException(error).message);
    }
  }

  Future<Map<String, dynamic>?> collect(String marketId) async {
    try {
      final data = await _api.collectMarketGarment(marketId);
      state = state.copyWith(
        items: state.items.map((item) {
          if (strOf(item['id']) != marketId) return item;
          return {
            ...item,
            'in_wardrobe': true,
            'collected_garment_id': data['garment_id'],
          };
        }).toList(),
      );
      return data;
    } catch (error) {
      state = state.copyWith(error: ApiClient.toException(error).message);
      return null;
    }
  }
}

final marketProvider = StateNotifierProvider<MarketController, MarketState>(
  (ref) => MarketController(ref.watch(apiProvider)),
);

// ---------------------------------------------------------------- 衣柜

class WardrobeState {
  const WardrobeState({this.loading = false, this.items = const [], this.error, this.filter = '全部'});
  final bool loading;
  final List<Map<String, dynamic>> items;
  final String? error;
  final String filter;

  WardrobeState copyWith({
    bool? loading,
    List<Map<String, dynamic>>? items,
    String? error,
    String? filter,
    bool clearError = false,
  }) =>
      WardrobeState(
        loading: loading ?? this.loading,
        items: items ?? this.items,
        error: clearError ? null : (error ?? this.error),
        filter: filter ?? this.filter,
      );
}

class WardrobeController extends StateNotifier<WardrobeState> {
  WardrobeController(this._api) : super(const WardrobeState());
  final ApiService _api;

  Future<void> load(String userId, {bool silent = false}) async {
    if (userId.isEmpty) return;
    if (!silent) state = state.copyWith(loading: true, clearError: true);
    try {
      final items = await _api.garments(userId);
      state = WardrobeState(items: items, filter: state.filter);
    } catch (error) {
      state = state.copyWith(loading: false, error: ApiClient.toException(error).message);
    }
  }

  void setFilter(String filter) => state = state.copyWith(filter: filter);

  Future<void> upload({
    required String userId,
    required List<File> files,
    required String category,
    int layer = 1,
  }) async {
    state = state.copyWith(loading: true, clearError: true);
    try {
      for (final file in files) {
        await _api.uploadGarment(
          file: file,
          ownerId: userId,
          category: category,
          layer: layer,
        );
      }
      await load(userId, silent: true);
    } catch (error) {
      state = state.copyWith(loading: false, error: ApiClient.toException(error).message);
      rethrow;
    }
  }

  Future<void> importUrl({
    required String userId,
    required String url,
    String category = 'auto',
    int layer = 1,
  }) async {
    state = state.copyWith(loading: true, clearError: true);
    try {
      await _api.importGarmentUrl(url: url, ownerId: userId, category: category, layer: layer);
      await load(userId, silent: true);
    } catch (error) {
      state = state.copyWith(loading: false, error: ApiClient.toException(error).message);
      rethrow;
    }
  }

  Future<void> remove(String userId, String garmentId) async {
    try {
      await _api.deleteGarment(garmentId);
      state = state.copyWith(items: state.items.where((e) => strOf(e['id']) != garmentId).toList());
    } catch (error) {
      state = state.copyWith(error: ApiClient.toException(error).message);
    }
  }

  Future<Map<String, dynamic>?> share(String garmentId) async {
    try {
      return await _api.shareGarmentToMarket(garmentId);
    } catch (error) {
      state = state.copyWith(error: ApiClient.toException(error).message);
      return null;
    }
  }

  List<Map<String, dynamic>> get readyItems =>
      state.items.where((e) => strOf(e['status'], 'ready') == 'ready' || strOf(e['status']) == 'succeeded').toList();
}

final wardrobeProvider = StateNotifierProvider<WardrobeController, WardrobeState>(
  (ref) => WardrobeController(ref.watch(apiProvider)),
);

// ---------------------------------------------------------------- 社区

class CommunityState {
  const CommunityState({
    this.loading = false,
    this.items = const [],
    this.error,
    this.tab = 'recommend',
    this.keyword = '',
    this.page = 1,
    this.hasMore = true,
  });
  final bool loading;
  final List<Map<String, dynamic>> items;
  final String? error;
  final String tab;
  final String keyword;
  final int page;
  final bool hasMore;

  CommunityState copyWith({
    bool? loading,
    List<Map<String, dynamic>>? items,
    String? error,
    String? tab,
    String? keyword,
    int? page,
    bool? hasMore,
    bool clearError = false,
  }) =>
      CommunityState(
        loading: loading ?? this.loading,
        items: items ?? this.items,
        error: clearError ? null : (error ?? this.error),
        tab: tab ?? this.tab,
        keyword: keyword ?? this.keyword,
        page: page ?? this.page,
        hasMore: hasMore ?? this.hasMore,
      );
}

class CommunityController extends StateNotifier<CommunityState> {
  CommunityController(this._api) : super(const CommunityState());
  final ApiService _api;

  Future<void> load({String? tab, String? keyword, bool refresh = true}) async {
    final nextTab = tab ?? state.tab;
    final nextKeyword = keyword ?? state.keyword;
    if (refresh) {
      state = state.copyWith(loading: true, tab: nextTab, keyword: nextKeyword, page: 1, clearError: true);
    }
    try {
      final data = await _api.communityPosts(tab: nextTab, keyword: nextKeyword, page: refresh ? 1 : state.page + 1);
      final items = listOfMaps(data['items']);
      state = state.copyWith(
        loading: false,
        items: refresh ? items : [...state.items, ...items],
        page: refresh ? 1 : state.page + 1,
        hasMore: items.length >= 12,
      );
    } catch (error) {
      state = state.copyWith(loading: false, error: ApiClient.toException(error).message);
    }
  }

  Future<void> loadMore() async {
    if (state.loading || !state.hasMore) return;
    await load(refresh: false);
  }

  Future<void> toggleLike(String postId) async {
    try {
      final data = await _api.toggleLike(postId);
      final liked = boolOf(data['liked']);
      final likes = intOf(data['likes']);
      state = state.copyWith(
        items: state.items.map((item) {
          if (strOf(item['id']) != postId) return item;
          return {...item, 'liked': liked, 'likes': likes};
        }).toList(),
      );
    } catch (_) {}
  }

  void removePost(String postId) {
    state = state.copyWith(items: state.items.where((e) => strOf(e['id']) != postId).toList());
  }
}

final communityProvider = StateNotifierProvider<CommunityController, CommunityState>(
  (ref) => CommunityController(ref.watch(apiProvider)),
);

// ---------------------------------------------------------------- 通用异步请求

final growthProvider = FutureProvider<Map<String, dynamic>>((ref) async {
  return ref.watch(apiProvider).growth();
});

final pointsProvider = FutureProvider.family<Map<String, dynamic>, String>((ref, filter) async {
  return ref.watch(apiProvider).pointsLedger(filter: filter);
});

final earningsProvider = FutureProvider<Map<String, dynamic>>((ref) async {
  return ref.watch(apiProvider).earnings();
});

final outfitsProvider = FutureProvider.family<List<Map<String, dynamic>>, String>((ref, avatarId) async {
  return ref.watch(apiProvider).outfits(avatarId: avatarId.isEmpty ? null : avatarId);
});

final avatarsProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final auth = ref.watch(authProvider);
  if (!auth.signedIn) return const [];
  return ref.watch(apiProvider).avatars(auth.userId);
});
