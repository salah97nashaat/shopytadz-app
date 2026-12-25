import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/config/app_config.dart';
import '../core/constants/syria_data.dart';
import '../data/shopy_repository.dart';
import '../models/models.dart';

class AppController extends ChangeNotifier {
  final ShopyRepository repo;

  AppController(this.repo);

  bool _initialized = false;
  bool _loadingListings = false;
  ThemeMode _themeMode = ThemeMode.light;

  UserProfile? _currentUser;
  List<AdListing> _listings = [];
  List<AdListing> _myListings = [];
  Set<String> _favoriteIds = {};
  Set<String> _blockedUserIds = {};
  List<ChatConversation> _conversations = [];
  List<ContentReport> _pendingReports = [];
  List<PromoBanner> _liveBanners = [];
  List<PromoBanner> _allBanners = [];
  String _supportWhatsapp = '+963999189637';

  AdCategory? _selectedCategory;
  String? _selectedGovernorate;
  String _searchQuery = '';

  bool get initialized => _initialized;
  bool get loadingListings => _loadingListings;
  bool get isDemoMode => repo.isDemoMode;
  ThemeMode get themeMode => _themeMode;
  bool get isDarkMode => _themeMode == ThemeMode.dark;

  UserProfile? get currentUser => _currentUser;
  bool get isLoggedIn => _currentUser != null;

  AdCategory? get selectedCategory => _selectedCategory;
  String? get selectedGovernorate => _selectedGovernorate;
  String get searchQuery => _searchQuery;

  List<AdListing> get visibleListings {
    final filtered = _listings
        .where((ad) => !_blockedUserIds.contains(ad.sellerId))
        .toList();
    filtered.sort((a, b) {
      final fa = a.isActivelyFeatured ? 1 : 0;
      final fb = b.isActivelyFeatured ? 1 : 0;
      if (fa != fb) return fb.compareTo(fa);
      return b.createdAt.compareTo(a.createdAt);
    });
    return filtered;
  }

  List<AdListing> get myListings => _myListings;

  List<AdListing> get favoriteListings => visibleListings
      .where((ad) => _favoriteIds.contains(ad.id))
      .toList();

  List<ChatConversation> get conversations => _conversations
      .where((c) => !_blockedUserIds.contains(c.otherUserId))
      .toList();

  List<ContentReport> get pendingReports => _pendingReports;
  List<PromoBanner> get liveBanners => _liveBanners;
  List<PromoBanner> get allBanners => _allBanners;
  String get supportWhatsapp => _supportWhatsapp;
  Set<String> get blockedUserIds => _blockedUserIds;

  bool isFavorite(String listingId) => _favoriteIds.contains(listingId);

  Future<void> init() async {
    try {
      await repo.init();
    } catch (_) {}
    try {
      final prefs = await SharedPreferences.getInstance();
      final dark = prefs.getBool('shopytadz_dark_mode') ?? false;
      _themeMode = dark ? ThemeMode.dark : ThemeMode.light;
    } catch (_) {}

    try {
      _currentUser = await repo.restoreSession();
    } catch (_) {
      _currentUser = null;
    }

    _initialized = true;
    notifyListeners();

    await Future.wait([
      refreshListings(),
      refreshBanners(),
      refreshSupportWhatsapp(),
    ]);
    if (_currentUser != null) {
      await _loadUserData();
    }
  }

  Future<void> toggleDarkMode(bool dark) async {
    _themeMode = dark ? ThemeMode.dark : ThemeMode.light;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('shopytadz_dark_mode', dark);
  }

  Future<void> _loadUserData() async {
    final user = _currentUser;
    if (user == null) return;
    try {
      final results = await Future.wait([
        repo.fetchMyListings(user.id),
        repo.fetchFavoriteIds(user.id),
        repo.fetchBlockedUserIds(user.id),
        repo.fetchConversations(user.id),
      ]);
      _myListings = results[0] as List<AdListing>;
      _favoriteIds = results[1] as Set<String>;
      _blockedUserIds = results[2] as Set<String>;
      _conversations = results[3] as List<ChatConversation>;
      if (user.isAdmin) {
        _pendingReports = await repo.fetchPendingReports();
        _allBanners = await repo.fetchBanners(includeAll: true);
      }
      notifyListeners();
    } catch (_) {}
  }

  Future<void> refreshListings() async {
    _loadingListings = true;
    notifyListeners();
    try {
      _listings = await repo.fetchListings(
        category: _selectedCategory,
        governorate: _selectedGovernorate,
        query: _searchQuery,
      );
    } catch (_) {
      // Keep UI responsive even on temporary network failure
    } finally {
      _loadingListings = false;
      notifyListeners();
    }
  }

  Future<void> setCategory(AdCategory? category) async {
    _selectedCategory = category;
    await refreshListings();
  }

  Future<void> setGovernorate(String? governorate) async {
    _selectedGovernorate = governorate;
    await refreshListings();
  }

  Future<void> setSearchQuery(String query) async {
    _searchQuery = query;
    await refreshListings();
  }

  Future<void> clearFilters() async {
    _selectedCategory = null;
    _selectedGovernorate = null;
    _searchQuery = '';
    await refreshListings();
  }

  Future<void> register({
    required String fullName,
    required String phone,
    required String password,
    required String governorate,
  }) async {
    _currentUser = await repo.registerWithSyrianPhone(
      fullName: fullName,
      phone: phone,
      password: password,
      governorate: governorate,
    );
    await _loadUserData();
    notifyListeners();
  }

  Future<void> login({
    required String phone,
    required String password,
  }) async {
    _currentUser = await repo.loginWithSyrianPhone(
      phone: phone,
      password: password,
    );
    await _loadUserData();
    notifyListeners();
  }

  Future<void> logout() async {
    await repo.logout();
    _currentUser = null;
    _myListings = [];
    _favoriteIds = {};
    _blockedUserIds = {};
    _conversations = [];
    _pendingReports = [];
    notifyListeners();
  }

  Future<void> deleteMyAccount() async {
    await repo.deleteMyAccount();
    _currentUser = null;
    _myListings = [];
    _favoriteIds = {};
    _blockedUserIds = {};
    _conversations = [];
    _pendingReports = [];
    await refreshListings();
    notifyListeners();
  }

  Future<void> updateProfile({
    required String fullName,
    required String governorate,
  }) async {
    _currentUser = await repo.updateProfile(
      fullName: fullName,
      governorate: governorate,
    );
    notifyListeners();
  }

  Future<void> changeMyPhone(String newPhone) async {
    _currentUser = await repo.changeMyPhone(newPhone);
    await refreshListings();
    await _loadUserData();
    notifyListeners();
  }

  Future<AdListing> publishListing({
    required String title,
    required String description,
    required AdCategory category,
    required int priceSyp,
    required bool negotiable,
    required String governorate,
    required String neighborhood,
    required String condition,
    required Map<String, String> specs,
    required bool showPhone,
    required List<({String filename, Uint8List bytes})> images,
  }) async {
    final created = await repo.createListing(
      title: title,
      description: description,
      category: category,
      priceSyp: priceSyp,
      negotiable: negotiable,
      governorate: governorate,
      neighborhood: neighborhood,
      condition: condition,
      specs: specs,
      showPhone: showPhone,
      images: images,
    );
    await refreshListings();
    await _loadUserData();
    return created;
  }

  Future<void> markListingSold(String listingId, {required bool sold}) async {
    await repo.updateListingStatus(listingId, sold ? 'sold' : 'active');
    await refreshListings();
    await _loadUserData();
  }

  Future<void> updateListingPrice(String listingId, int newPriceSyp) async {
    await repo.updateListingPrice(listingId, newPriceSyp);
    await refreshListings();
    await _loadUserData();
  }

  Future<void> deleteListing(String listingId) async {
    await repo.deleteListing(listingId);
    await refreshListings();
    await _loadUserData();
  }

  Future<void> toggleFavorite(String listingId) async {
    final user = _currentUser;
    if (user == null) return;
    final added = await repo.toggleFavorite(user.id, listingId);
    if (added) {
      _favoriteIds.add(listingId);
    } else {
      _favoriteIds.remove(listingId);
    }
    notifyListeners();
  }

  Future<ChatConversation> startChatForListing(AdListing listing) async {
    final user = _currentUser;
    if (user == null) {
      throw const ShopyException('يرجى تسجيل الدخول لبدء المحادثة');
    }
    final conv = await repo.getOrCreateConversation(
      listing: listing,
      buyer: user,
    );
    _conversations = await repo.fetchConversations(user.id);
    notifyListeners();
    return conv;
  }

  Future<void> refreshConversations() async {
    final user = _currentUser;
    if (user == null) return;
    _conversations = await repo.fetchConversations(user.id);
    notifyListeners();
  }

  Future<void> blockUser(String targetUserId) async {
    final user = _currentUser;
    if (user == null) return;
    await repo.blockUser(user.id, targetUserId);
    _blockedUserIds.add(targetUserId);
    notifyListeners();
  }

  Future<void> unblockUser(String targetUserId) async {
    final user = _currentUser;
    if (user == null) return;
    await repo.unblockUser(user.id, targetUserId);
    _blockedUserIds.remove(targetUserId);
    notifyListeners();
  }

  Future<void> reportContent({
    String? listingId,
    String? reportedUserId,
    required String reason,
    String details = '',
  }) async {
    final user = _currentUser;
    if (user == null) {
      throw const ShopyException('يرجى تسجيل الدخول لإرسال بلاغ');
    }
    await repo.submitReport(
      reporterId: user.id,
      listingId: listingId,
      reportedUserId: reportedUserId,
      reason: reason,
      details: details,
    );
    if (user.isAdmin) {
      _pendingReports = await repo.fetchPendingReports();
      notifyListeners();
    }
  }

  Future<void> resolveReport(String reportId, String status) async {
    await repo.resolveReport(reportId, status);
    _pendingReports = await repo.fetchPendingReports();
    notifyListeners();
  }

  Future<void> setListingFeatured(
    String listingId, {
    required bool featured,
    DateTime? until,
  }) async {
    await repo.setListingFeatured(listingId, featured: featured, until: until);
    await refreshListings();
    await _loadUserData();
  }

  Future<void> refreshBanners() async {
    try {
      _liveBanners = await repo.fetchBanners(includeAll: false);
      if (_currentUser?.isAdmin == true) {
        _allBanners = await repo.fetchBanners(includeAll: true);
      }
      notifyListeners();
    } catch (_) {}
  }

  Future<void> createBanner({
    required String title,
    required String actionUrl,
    required Uint8List imageBytes,
    DateTime? expiresAt,
  }) async {
    await repo.createBanner(
      title: title,
      actionUrl: actionUrl,
      imageBytes: imageBytes,
      expiresAt: expiresAt,
    );
    await refreshBanners();
  }

  Future<void> toggleBannerActive(String bannerId, bool active) async {
    await repo.toggleBannerActive(bannerId, active);
    await refreshBanners();
  }

  Future<void> deleteBanner(String bannerId) async {
    await repo.deleteBanner(bannerId);
    await refreshBanners();
  }

  Future<void> refreshSupportWhatsapp() async {
    try {
      _supportWhatsapp = await repo.fetchSupportWhatsapp();
      notifyListeners();
    } catch (_) {}
  }

  Future<void> updateSupportWhatsapp(String phone) async {
    await repo.updateSupportWhatsapp(phone);
    _supportWhatsapp = phone.trim();
    notifyListeners();
  }

  static AppController createDefault() {
    final repo = AppConfig.isSupabaseConfigured
        ? SupabaseShopyRepository()
        : DemoShopyRepository();
    return AppController(repo);
  }
}
