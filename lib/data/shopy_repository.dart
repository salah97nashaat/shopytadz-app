import 'dart:typed_data';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';
import '../core/config/app_config.dart';
import '../core/constants/syria_data.dart';
import '../models/models.dart';

class ShopyException implements Exception {
  final String message;
  const ShopyException(this.message);

  @override
  String toString() => message;
}

abstract class ShopyRepository {
  bool get isDemoMode;

  Future<void> init();
  Future<UserProfile?> restoreSession();

  Future<UserProfile> registerWithSyrianPhone({
    required String fullName,
    required String phone,
    required String password,
    required String governorate,
  });

  Future<UserProfile> loginWithSyrianPhone({
    required String phone,
    required String password,
  });

  Future<void> logout();
  Future<void> deleteMyAccount();
  Future<UserProfile> updateProfile({
    required String fullName,
    required String governorate,
  });
  Future<UserProfile> changeMyPhone(String newPhone);

  Future<List<AdListing>> fetchListings({
    AdCategory? category,
    String? governorate,
    String? query,
    bool includeSold = true,
  });

  Future<List<AdListing>> fetchMyListings(String userId);

  Future<AdListing> createListing({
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
  });

  Future<void> updateListingStatus(String listingId, String status);
  Future<void> updateListingPrice(String listingId, int newPriceSyp);
  Future<void> setListingFeatured(String listingId, {required bool featured, DateTime? until});
  Future<void> deleteListing(String listingId);
  Future<void> incrementViews(String listingId);

  Future<Set<String>> fetchFavoriteIds(String userId);
  Future<bool> toggleFavorite(String userId, String listingId);

  Future<List<ChatConversation>> fetchConversations(String userId);
  Future<ChatConversation> getOrCreateConversation({
    required AdListing listing,
    required UserProfile buyer,
  });
  Future<List<ChatMessage>> fetchMessages(String conversationId);
  Future<ChatMessage> sendMessage({
    required String conversationId,
    required String senderId,
    required String body,
  });
  Stream<List<ChatMessage>> watchMessages(String conversationId);

  Future<Set<String>> fetchBlockedUserIds(String userId);
  Future<void> blockUser(String blockerId, String blockedId);
  Future<void> unblockUser(String blockerId, String blockedId);

  Future<void> submitReport({
    required String reporterId,
    String? listingId,
    String? reportedUserId,
    required String reason,
    String details = '',
  });

  Future<List<ContentReport>> fetchPendingReports();
  Future<void> resolveReport(String reportId, String status);

  // Admin Banners & Dynamic Support Contact
  Future<List<PromoBanner>> fetchBanners({bool includeAll = false});
  Future<PromoBanner> createBanner({
    required String title,
    required String actionUrl,
    required Uint8List imageBytes,
    DateTime? expiresAt,
  });
  Future<void> toggleBannerActive(String bannerId, bool active);
  Future<void> deleteBanner(String bannerId);
  Future<String> fetchSupportWhatsapp();
  Future<void> updateSupportWhatsapp(String phone);
}

// ============================================================================
// SUPABASE LIVE REPOSITORY (ZERO-COST SERVERLESS)
// ============================================================================

class SupabaseShopyRepository implements ShopyRepository {
  SupabaseClient get _client => Supabase.instance.client;
  final _uuid = const Uuid();

  @override
  bool get isDemoMode => false;

  String _syntheticEmail(String normalizedPhone) {
    final digits = normalizedPhone.replaceAll(RegExp(r'[^0-9]'), '');
    return '$digits@${AppConfig.syntheticAuthDomain}';
  }

  @override
  Future<void> init() async {
    await Supabase.initialize(
      url: AppConfig.supabaseUrl,
      publishableKey: AppConfig.supabaseAnonKey,
    );
  }

  @override
  Future<UserProfile?> restoreSession() async {
    final user = _client.auth.currentUser;
    if (user == null) return null;
    try {
      final data = await _client
          .from('profiles')
          .select()
          .eq('id', user.id)
          .maybeSingle();
      if (data == null) return null;
      return UserProfile.fromMap(data);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<UserProfile> registerWithSyrianPhone({
    required String fullName,
    required String phone,
    required String password,
    required String governorate,
  }) async {
    final normalized = normalizeSyrianPhone(phone);
    if (normalized == null) {
      throw const ShopyException('يرجى إدخال رقم هاتف صحيح (يبدأ بـ 09)');
    }
    if (fullName.trim().length < 2) {
      throw const ShopyException('يرجى إدخال الاسم الكامل');
    }
    if (password.length < 6) {
      throw const ShopyException('كلمة المرور يجب أن تكون 6 أحرف أو أرقام على الأقل');
    }

    try {
      final res = await _client.auth.signUp(
        email: _syntheticEmail(normalized),
        password: password,
        data: {
          'full_name': fullName.trim(),
          'phone': normalized,
          'governorate': governorate,
        },
      );
      final uid = res.user?.id;
      if (uid == null) {
        throw const ShopyException('تعذر إنشاء الحساب، يرجى المحاولة لاحقاً');
      }

      final profileMap = {
        'id': uid,
        'full_name': fullName.trim(),
        'phone': normalized,
        'governorate': governorate,
      };
      await _client.from('profiles').upsert(profileMap);
      final saved = await _client
          .from('profiles')
          .select()
          .eq('id', uid)
          .single();
      return UserProfile.fromMap(saved);
    } on AuthException catch (e) {
      final msg = e.message.toLowerCase();
      if (msg.contains('already registered') || msg.contains('exists')) {
        throw const ShopyException(
          'هذا الرقم مسجل مسبقاً، يرجى تسجيل الدخول بدلاً من ذلك',
        );
      }
      throw ShopyException('خطأ في التسجيل: ${e.message}');
    } catch (e) {
      if (e is ShopyException) rethrow;
      throw const ShopyException('تعذر الاتصال بالسيرفر، تحقق من الإنترنت');
    }
  }

  @override
  Future<UserProfile> loginWithSyrianPhone({
    required String phone,
    required String password,
  }) async {
    final normalized = normalizeSyrianPhone(phone);
    if (normalized == null) {
      throw const ShopyException('يرجى إدخال رقم هاتف صحيح (يبدأ بـ 09)');
    }

    try {
      final res = await _client.auth.signInWithPassword(
        email: _syntheticEmail(normalized),
        password: password,
      );
      final uid = res.user?.id;
      if (uid == null) {
        throw const ShopyException('رقم الهاتف أو كلمة المرور غير صحيحة');
      }
      final data = await _client
          .from('profiles')
          .select()
          .eq('id', uid)
          .maybeSingle();
      if (data == null) {
        final meta = res.user?.userMetadata ?? {};
        final fallback = {
          'id': uid,
          'full_name': (meta['full_name'] ?? 'مستخدم').toString(),
          'phone': normalized,
          'governorate': (meta['governorate'] ?? 'دمشق').toString(),
        };
        await _client.from('profiles').upsert(fallback);
        return UserProfile.fromMap(fallback);
      }
      return UserProfile.fromMap(data);
    } on AuthException {
      throw const ShopyException('رقم الهاتف أو كلمة المرور غير صحيحة');
    } catch (e) {
      if (e is ShopyException) rethrow;
      throw const ShopyException('تعذر تسجيل الدخول، تحقق من الاتصال بالإنترنت');
    }
  }

  @override
  Future<void> logout() async {
    await _client.auth.signOut();
  }

  @override
  Future<void> deleteMyAccount() async {
    await _client.rpc('delete_my_account');
    await _client.auth.signOut();
  }

  @override
  Future<UserProfile> updateProfile({
    required String fullName,
    required String governorate,
  }) async {
    final uid = _client.auth.currentUser?.id;
    if (uid == null) throw const ShopyException('يرجى تسجيل الدخول أولاً');
    final updated = await _client
        .from('profiles')
        .update({
          'full_name': fullName.trim(),
          'governorate': governorate,
        })
        .eq('id', uid)
        .select()
        .single();
    return UserProfile.fromMap(updated);
  }

  @override
  Future<UserProfile> changeMyPhone(String newPhone) async {
    final uid = _client.auth.currentUser?.id;
    if (uid == null) throw const ShopyException('يرجى تسجيل الدخول أولاً');
    final normalized = normalizeSyrianPhone(newPhone);
    if (normalized == null) {
      throw const ShopyException('يرجى إدخال رقم هاتف صحيح (يبدأ بـ 09)');
    }
    try {
      await _client.rpc('change_my_phone', params: {
        'p_new_phone': normalized,
      });
      final updated = await _client
          .from('profiles')
          .select()
          .eq('id', uid)
          .single();
      return UserProfile.fromMap(updated);
    } on PostgrestException catch (e) {
      if (e.message.contains('PHONE_ALREADY_USED')) {
        throw const ShopyException('هذا الرقم مستخدم بالفعل في حساب آخر');
      }
      throw ShopyException('تعذر تغيير الرقم: ${e.message}');
    } catch (e) {
      if (e is ShopyException) rethrow;
      throw const ShopyException('تعذر تغيير الرقم، تحقق من الاتصال بالإنترنت');
    }
  }

  @override
  Future<List<AdListing>> fetchListings({
    AdCategory? category,
    String? governorate,
    String? query,
    bool includeSold = true,
  }) async {
    var req = _client
        .from('listings')
        .select('*, profiles!listings_seller_id_fkey(full_name, phone)');

    if (!includeSold) {
      req = req.eq('status', 'active');
    } else {
      req = req.inFilter('status', ['active', 'sold']);
    }

    if (category != null) {
      req = req.eq('category', category.id);
    }
    if (governorate != null && governorate.isNotEmpty) {
      req = req.eq('governorate', governorate);
    }

    final rows = await req.order('created_at', ascending: false).limit(100);
    var list = (rows as List)
        .map((e) => AdListing.fromMap(Map<String, dynamic>.from(e as Map)))
        .toList();

    if (query != null && query.trim().isNotEmpty) {
      final q = query.trim().toLowerCase();
      list = list.where((ad) {
        return ad.title.toLowerCase().contains(q) ||
            ad.description.toLowerCase().contains(q) ||
            ad.neighborhood.toLowerCase().contains(q) ||
            ad.governorate.toLowerCase().contains(q);
      }).toList();
    }

    return list;
  }

  @override
  Future<List<AdListing>> fetchMyListings(String userId) async {
    final rows = await _client
        .from('listings')
        .select('*, profiles!listings_seller_id_fkey(full_name, phone)')
        .eq('seller_id', userId)
        .order('created_at', ascending: false);
    return (rows as List)
        .map((e) => AdListing.fromMap(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  @override
  Future<AdListing> createListing({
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
    final uid = _client.auth.currentUser?.id;
    if (uid == null) throw const ShopyException('يرجى تسجيل الدخول لنشر إعلان');

    final uploadedUrls = <String>[];
    for (final img in images) {
      final path = '$uid/${_uuid.v4()}.jpg';
      await _client.storage.from('listing-images').uploadBinary(
            path,
            img.bytes,
            fileOptions: const FileOptions(
              contentType: 'image/jpeg',
              upsert: false,
            ),
          );
      final publicUrl =
          _client.storage.from('listing-images').getPublicUrl(path);
      uploadedUrls.add(publicUrl);
    }

    final row = await _client
        .from('listings')
        .insert({
          'seller_id': uid,
          'title': title.trim(),
          'description': description.trim(),
          'category': category.id,
          'price_syp': priceSyp,
          'negotiable': negotiable,
          'governorate': governorate,
          'neighborhood': neighborhood.trim(),
          'condition': condition,
          'specs': specs,
          'image_urls': uploadedUrls,
          'show_phone': showPhone,
          'status': 'active',
        })
        .select('*, profiles!listings_seller_id_fkey(full_name, phone)')
        .single();

    return AdListing.fromMap(Map<String, dynamic>.from(row));
  }

  @override
  Future<void> updateListingStatus(String listingId, String status) async {
    await _client.from('listings').update({'status': status}).eq('id', listingId);
  }

  @override
  Future<void> updateListingPrice(String listingId, int newPriceSyp) async {
    await _client
        .from('listings')
        .update({'price_syp': newPriceSyp})
        .eq('id', listingId);
  }

  @override
  Future<void> setListingFeatured(
    String listingId, {
    required bool featured,
    DateTime? until,
  }) async {
    await _client.from('listings').update({
      'is_featured': featured,
      'featured_until': featured ? until?.toIso8601String() : null,
    }).eq('id', listingId);
  }

  @override
  Future<void> deleteListing(String listingId) async {
    await _client.from('listings').delete().eq('id', listingId);
  }

  @override
  Future<void> incrementViews(String listingId) async {
    try {
      await _client.rpc('increment_listing_views', params: {
        'p_listing_id': listingId,
      });
    } catch (_) {}
  }

  @override
  Future<Set<String>> fetchFavoriteIds(String userId) async {
    final rows = await _client
        .from('favorites')
        .select('listing_id')
        .eq('user_id', userId);
    return (rows as List)
        .map((r) => (r as Map)['listing_id'].toString())
        .toSet();
  }

  @override
  Future<bool> toggleFavorite(String userId, String listingId) async {
    final existing = await _client
        .from('favorites')
        .select('listing_id')
        .eq('user_id', userId)
        .eq('listing_id', listingId)
        .maybeSingle();
    if (existing != null) {
      await _client
          .from('favorites')
          .delete()
          .eq('user_id', userId)
          .eq('listing_id', listingId);
      return false;
    } else {
      await _client.from('favorites').insert({
        'user_id': userId,
        'listing_id': listingId,
      });
      return true;
    }
  }

  @override
  Future<List<ChatConversation>> fetchConversations(String userId) async {
    final rows = await _client
        .from('conversations')
        .select(
          '*, buyer:profiles!conversations_buyer_id_fkey(id, full_name, phone), seller:profiles!conversations_seller_id_fkey(id, full_name, phone)',
        )
        .or('buyer_id.eq.$userId,seller_id.eq.$userId')
        .order('last_message_at', ascending: false);

    return (rows as List).map((raw) {
      final m = Map<String, dynamic>.from(raw as Map);
      final isBuyer = m['buyer_id'] == userId;
      final other = (isBuyer ? m['seller'] : m['buyer']) as Map<String, dynamic>?;
      return ChatConversation(
        id: m['id'].toString(),
        listingId: m['listing_id']?.toString(),
        listingTitle: m['listing_title']?.toString() ?? '',
        buyerId: m['buyer_id'].toString(),
        sellerId: m['seller_id'].toString(),
        otherUserId: other?['id']?.toString() ??
            (isBuyer ? m['seller_id'].toString() : m['buyer_id'].toString()),
        otherUserName: other?['full_name']?.toString() ?? 'مستخدم',
        otherUserPhone: other?['phone']?.toString() ?? '',
        lastMessage: m['last_message']?.toString() ?? '',
        lastMessageAt:
            DateTime.tryParse(m['last_message_at']?.toString() ?? '') ??
            DateTime.now(),
      );
    }).toList();
  }

  @override
  Future<ChatConversation> getOrCreateConversation({
    required AdListing listing,
    required UserProfile buyer,
  }) async {
    final existing = await _client
        .from('conversations')
        .select()
        .eq('listing_id', listing.id)
        .eq('buyer_id', buyer.id)
        .eq('seller_id', listing.sellerId)
        .maybeSingle();

    final row = existing ??
        await _client
            .from('conversations')
            .insert({
              'listing_id': listing.id,
              'listing_title': listing.title,
              'buyer_id': buyer.id,
              'seller_id': listing.sellerId,
              'last_message': '',
            })
            .select()
            .single();

    return ChatConversation(
      id: row['id'].toString(),
      listingId: listing.id,
      listingTitle: listing.title,
      buyerId: buyer.id,
      sellerId: listing.sellerId,
      otherUserId: listing.sellerId,
      otherUserName: listing.sellerName,
      otherUserPhone: listing.sellerPhone,
      lastMessage: row['last_message']?.toString() ?? '',
      lastMessageAt:
          DateTime.tryParse(row['last_message_at']?.toString() ?? '') ??
          DateTime.now(),
    );
  }

  @override
  Future<List<ChatMessage>> fetchMessages(String conversationId) async {
    final rows = await _client
        .from('messages')
        .select()
        .eq('conversation_id', conversationId)
        .order('created_at', ascending: true);
    return (rows as List)
        .map((e) => ChatMessage.fromMap(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  @override
  Future<ChatMessage> sendMessage({
    required String conversationId,
    required String senderId,
    required String body,
  }) async {
    final row = await _client
        .from('messages')
        .insert({
          'conversation_id': conversationId,
          'sender_id': senderId,
          'body': body.trim(),
        })
        .select()
        .single();
    return ChatMessage.fromMap(Map<String, dynamic>.from(row));
  }

  @override
  Stream<List<ChatMessage>> watchMessages(String conversationId) {
    return _client
        .from('messages')
        .stream(primaryKey: ['id'])
        .eq('conversation_id', conversationId)
        .order('created_at', ascending: true)
        .map((rows) => rows.map(ChatMessage.fromMap).toList());
  }

  @override
  Future<Set<String>> fetchBlockedUserIds(String userId) async {
    final rows = await _client
        .from('blocked_users')
        .select('blocked_id')
        .eq('blocker_id', userId);
    return (rows as List)
        .map((r) => (r as Map)['blocked_id'].toString())
        .toSet();
  }

  @override
  Future<void> blockUser(String blockerId, String blockedId) async {
    await _client.from('blocked_users').upsert({
      'blocker_id': blockerId,
      'blocked_id': blockedId,
    });
  }

  @override
  Future<void> unblockUser(String blockerId, String blockedId) async {
    await _client
        .from('blocked_users')
        .delete()
        .eq('blocker_id', blockerId)
        .eq('blocked_id', blockedId);
  }

  @override
  Future<void> submitReport({
    required String reporterId,
    String? listingId,
    String? reportedUserId,
    required String reason,
    String details = '',
  }) async {
    await _client.from('reports').insert({
      'reporter_id': reporterId,
      'listing_id': listingId,
      'reported_user_id': reportedUserId,
      'reason': reason,
      'details': details.trim(),
    });
  }

  @override
  Future<List<ContentReport>> fetchPendingReports() async {
    final rows = await _client
        .from('reports')
        .select()
        .eq('status', 'pending')
        .order('created_at', ascending: false);
    return (rows as List)
        .map((e) => ContentReport.fromMap(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  @override
  Future<void> resolveReport(String reportId, String status) async {
    await _client.from('reports').update({'status': status}).eq('id', reportId);
  }

  @override
  Future<List<PromoBanner>> fetchBanners({bool includeAll = false}) async {
    try {
      final rows = await _client
          .from('banners')
          .select()
          .order('sort_order', ascending: true)
          .order('created_at', ascending: false);
      final all = (rows as List)
          .map((e) => PromoBanner.fromMap(Map<String, dynamic>.from(e as Map)))
          .toList();
      return includeAll ? all : all.where((b) => b.isLive).toList();
    } catch (_) {
      return const [];
    }
  }

  @override
  Future<PromoBanner> createBanner({
    required String title,
    required String actionUrl,
    required Uint8List imageBytes,
    DateTime? expiresAt,
  }) async {
    final uid = _client.auth.currentUser?.id;
    if (uid == null) throw const ShopyException('يرجى تسجيل الدخول');
    final path = '$uid/banner_${_uuid.v4()}.jpg';
    await _client.storage.from('listing-images').uploadBinary(
          path,
          imageBytes,
          fileOptions: const FileOptions(
            contentType: 'image/jpeg',
            upsert: false,
          ),
        );
    final publicUrl =
        _client.storage.from('listing-images').getPublicUrl(path);

    final row = await _client
        .from('banners')
        .insert({
          'title': title.trim(),
          'image_url': publicUrl,
          'action_url': actionUrl.trim(),
          'is_active': true,
          'expires_at': expiresAt?.toIso8601String(),
        })
        .select()
        .single();
    return PromoBanner.fromMap(Map<String, dynamic>.from(row));
  }

  @override
  Future<void> toggleBannerActive(String bannerId, bool active) async {
    await _client
        .from('banners')
        .update({'is_active': active})
        .eq('id', bannerId);
  }

  @override
  Future<void> deleteBanner(String bannerId) async {
    await _client.from('banners').delete().eq('id', bannerId);
  }

  @override
  Future<String> fetchSupportWhatsapp() async {
    try {
      final row = await _client
          .from('app_settings')
          .select('value')
          .eq('key', 'support_whatsapp')
          .maybeSingle();
      final val = row?['value']?.toString().trim();
      if (val != null && val.isNotEmpty) return val;
    } catch (_) {}
    return '+963999189637';
  }

  @override
  Future<void> updateSupportWhatsapp(String phone) async {
    await _client.from('app_settings').upsert({
      'key': 'support_whatsapp',
      'value': phone.trim(),
      'updated_at': DateTime.now().toIso8601String(),
    });
  }
}

// ============================================================================
// DEMO / PREVIEW REPOSITORY (WORKS IMMEDIATELY BEFORE SUPABASE SETUP)
// ============================================================================

class DemoShopyRepository implements ShopyRepository {
  final _uuid = const Uuid();
  UserProfile? _currentUser;
  final Map<String, ({UserProfile profile, String password})> _users = {};
  final List<AdListing> _listings = [];
  final Map<String, Set<String>> _favorites = {};
  final Map<String, Set<String>> _blocked = {};
  final List<ChatConversation> _conversations = [];
  final Map<String, List<ChatMessage>> _messages = {};
  final List<ContentReport> _reports = [];
  final List<PromoBanner> _banners = [];
  String _supportWhatsapp = '+963999189637';

  @override
  bool get isDemoMode => true;

  @override
  Future<void> init() async {
    if (_listings.isNotEmpty) return;

    final demoAdmin = UserProfile(
      id: 'demo-admin',
      fullName: 'صلاح الدين (إدارة)',
      phone: '+963999000111',
      governorate: 'دمشق',
      role: 'admin',
      createdAt: DateTime.now().subtract(const Duration(days: 60)),
    );
    final seller1 = UserProfile(
      id: 'demo-seller-1',
      fullName: 'أحمد الحلبي',
      phone: '+963944112233',
      governorate: 'حلب',
      createdAt: DateTime.now().subtract(const Duration(days: 30)),
    );
    final seller2 = UserProfile(
      id: 'demo-seller-2',
      fullName: 'رنا الدمشقية',
      phone: '+963933445566',
      governorate: 'دمشق',
      createdAt: DateTime.now().subtract(const Duration(days: 20)),
    );
    final seller3 = UserProfile(
      id: 'demo-seller-3',
      fullName: 'م. طارق الساحلي',
      phone: '+963955778899',
      governorate: 'اللاذقية',
      createdAt: DateTime.now().subtract(const Duration(days: 15)),
    );

    _users[demoAdmin.phone] = (profile: demoAdmin, password: 'Demo1234');
    _users[seller1.phone] = (profile: seller1, password: 'Demo1234');
    _users[seller2.phone] = (profile: seller2, password: 'Demo1234');
    _users[seller3.phone] = (profile: seller3, password: 'Demo1234');

    final now = DateTime.now();
    _listings.addAll([
      AdListing(
        id: 'ad-1',
        sellerId: seller2.id,
        sellerName: seller2.fullName,
        sellerPhone: seller2.phone,
        title: 'شقة سوبر ديلوكس للبيع في المزة فيلات شرقية',
        description:
            'شقة جاهزة للسكن الفوري بإكساء حديث بالكامل، طابق ثالث فني مع مصعد شغال 24 ساعة وطاقة شمسية للدرج، إطلالة مفتوحة وتجهيز ممتاز.',
        category: AdCategory.realEstate,
        priceSyp: 1450000000,
        negotiable: true,
        governorate: 'دمشق',
        neighborhood: 'المزة فيلات شرقية',
        condition: 'جاهز للسكن',
        specs: {
          'نوع العرض': 'للبيع',
          'المساحة': '140 م²',
          'عدد الغرف': '4 غرف وصالون',
          'الطابق': 'الثالث',
        },
        showPhone: true,
        viewsCount: 142,
        createdAt: now.subtract(const Duration(hours: 2)),
      ),
      AdListing(
        id: 'ad-2',
        sellerId: seller1.id,
        sellerName: seller1.fullName,
        sellerPhone: seller1.phone,
        title: 'كيا ريو 2018 خالية من الداخل بحالة ممتازة',
        description:
            'سيارة كيا ريو موديل 2018، غيار أوتوماتيك، مكيف ثلج، دواليب جديدة، صيانة دورية كاملة في حلب، فحص كامل متاح.',
        category: AdCategory.cars,
        priceSyp: 165000000,
        negotiable: true,
        governorate: 'حلب',
        neighborhood: 'الفرقان',
        condition: 'مستعمل - بحالة ممتازة',
        specs: {
          'الماركة': 'كيا (Kia)',
          'سنة الصنع': '2018',
          'ناقل الحركة': 'أوتوماتيك',
        },
        showPhone: true,
        viewsCount: 98,
        createdAt: now.subtract(const Duration(hours: 5)),
      ),
      AdListing(
        id: 'ad-3',
        sellerId: seller3.id,
        sellerName: seller3.fullName,
        sellerPhone: seller3.phone,
        title: 'آيفون 15 برو ماكس 256 جيجا — نظافة 100%',
        description:
            'جهاز iPhone 15 Pro Max ذاكرة 256GB لون تيتانيوم طبيعي، بطارية 96%، مع الكرتونة والكبل الأصلي بدون أي خدوش.',
        category: AdCategory.electronics,
        priceSyp: 14800000,
        negotiable: false,
        governorate: 'اللاذقية',
        neighborhood: 'المشروع السابع',
        condition: 'مستعمل - بحالة ممتازة',
        specs: {
          'السعة': '256 GB',
          'الملحقات': 'كرتونة + شاحن أصلي',
        },
        showPhone: true,
        viewsCount: 215,
        createdAt: now.subtract(const Duration(hours: 9)),
      ),
      AdListing(
        id: 'ad-4',
        sellerId: seller1.id,
        sellerName: seller1.fullName,
        sellerPhone: seller1.phone,
        title: 'منظومة طاقة شمسية كاملة 5 كيلو مع بطاريات ليثيوم',
        description:
            'إنفرتر 5.5KW هايبرد مع 6 ألواح مونو 550 واط وبطارية ليثيوم 100 أمبير، كفالة حقيقية لمدة سنة مع إمكانية التركيب.',
        category: AdCategory.machinery,
        priceSyp: 29500000,
        negotiable: true,
        governorate: 'حمص',
        neighborhood: 'الوعر',
        condition: 'جديد',
        specs: {
          'الاستطاعة': '5.5 كيلو واط',
          'الكفالة': 'سنة كاملة',
        },
        showPhone: true,
        viewsCount: 76,
        createdAt: now.subtract(const Duration(days: 1)),
      ),
      AdListing(
        id: 'ad-5',
        sellerId: seller2.id,
        sellerName: seller2.fullName,
        sellerPhone: seller2.phone,
        title: 'دروس خصوصية رياضيات وفيزياء لطلاب البكالوريا والتاسع',
        description:
            'مدرسة اختصاصية بخبرة 10 سنوات في منهاج البكالوريا العلمي والتاسع، شرح مبسط وحل نماذج امتحانية كاملة حضورياً في دمشق أو أونلاين.',
        category: AdCategory.tutors,
        priceSyp: 120000,
        negotiable: false,
        governorate: 'دمشق',
        neighborhood: 'أبو رمانة',
        condition: 'حضوري وأونلاين',
        specs: {
          'المادة': 'رياضيات وفيزياء',
          'المرحلة': 'بكالوريا وتاسع',
          'طريقة التدريس': 'حضوري / أونلاين',
        },
        showPhone: true,
        viewsCount: 64,
        createdAt: now.subtract(const Duration(days: 1, hours: 6)),
      ),
      AdListing(
        id: 'ad-6',
        sellerId: seller3.id,
        sellerName: seller3.fullName,
        sellerPhone: seller3.phone,
        title: 'مطلوب مصمم غرافيك ومحرر فيديو للعمل في شركة تسويق',
        description:
            'تعلن شركتنا في طرطوس عن حاجتها لمصمم غرافيك ومونتاج فيديو بدوام كامل أو عن بعد، يفضل وجود معرض أعمال سابق.',
        category: AdCategory.jobs,
        priceSyp: 3500000,
        negotiable: true,
        governorate: 'طرطوس',
        neighborhood: 'وسط المدينة',
        condition: 'دوام كامل',
        specs: {
          'نوع الدوام': 'دوام كامل / عن بعد',
          'الراتب الشهري': '3,500,000 ل.س',
        },
        showPhone: true,
        viewsCount: 189,
        createdAt: now.subtract(const Duration(days: 2)),
      ),
    ]);
  }

  @override
  Future<UserProfile?> restoreSession() async => _currentUser;

  @override
  Future<UserProfile> registerWithSyrianPhone({
    required String fullName,
    required String phone,
    required String password,
    required String governorate,
  }) async {
    final normalized = normalizeSyrianPhone(phone);
    if (normalized == null) {
      throw const ShopyException('يرجى إدخال رقم هاتف صحيح (يبدأ بـ 09)');
    }
    if (fullName.trim().length < 2) {
      throw const ShopyException('يرجى إدخال الاسم الكامل');
    }
    if (password.length < 6) {
      throw const ShopyException('كلمة المرور يجب أن تكون 6 أحرف أو أرقام على الأقل');
    }
    if (_users.containsKey(normalized)) {
      throw const ShopyException('هذا الرقم مسجل مسبقاً، يرجى تسجيل الدخول');
    }
    final user = UserProfile(
      id: _uuid.v4(),
      fullName: fullName.trim(),
      phone: normalized,
      governorate: governorate,
      createdAt: DateTime.now(),
    );
    _users[normalized] = (profile: user, password: password);
    _currentUser = user;
    return user;
  }

  @override
  Future<UserProfile> loginWithSyrianPhone({
    required String phone,
    required String password,
  }) async {
    final normalized = normalizeSyrianPhone(phone);
    if (normalized == null) {
      throw const ShopyException('يرجى إدخال رقم هاتف صحيح (يبدأ بـ 09)');
    }
    final entry = _users[normalized];
    if (entry == null || entry.password != password) {
      throw const ShopyException(
        'رقم الهاتف أو كلمة المرور غير صحيحة (للتجربة: 0999000111 / Demo1234)',
      );
    }
    _currentUser = entry.profile;
    return entry.profile;
  }

  @override
  Future<void> logout() async {
    _currentUser = null;
  }

  @override
  Future<void> deleteMyAccount() async {
    final uid = _currentUser?.id;
    if (uid != null) {
      _listings.removeWhere((e) => e.sellerId == uid);
      _users.remove(_currentUser!.phone);
      _favorites.remove(uid);
      _blocked.remove(uid);
    }
    _currentUser = null;
  }

  @override
  Future<UserProfile> updateProfile({
    required String fullName,
    required String governorate,
  }) async {
    if (_currentUser == null) {
      throw const ShopyException('يرجى تسجيل الدخول أولاً');
    }
    final updated = _currentUser!.copyWith(
      fullName: fullName.trim(),
      governorate: governorate,
    );
    final old = _users[_currentUser!.phone];
    if (old != null) {
      _users[_currentUser!.phone] = (profile: updated, password: old.password);
    }
    _currentUser = updated;
    return updated;
  }

  @override
  Future<UserProfile> changeMyPhone(String newPhone) async {
    if (_currentUser == null) {
      throw const ShopyException('يرجى تسجيل الدخول أولاً');
    }
    final normalized = normalizeSyrianPhone(newPhone);
    if (normalized == null) {
      throw const ShopyException('يرجى إدخال رقم هاتف صحيح (يبدأ بـ 09)');
    }
    if (_users.containsKey(normalized) &&
        _users[normalized]!.profile.id != _currentUser!.id) {
      throw const ShopyException('هذا الرقم مستخدم بالفعل في حساب آخر');
    }
    final oldPhone = _currentUser!.phone;
    final oldEntry = _users.remove(oldPhone);
    final updated = _currentUser!.copyWith(phone: normalized);
    _users[normalized] = (
      profile: updated,
      password: oldEntry?.password ?? 'Demo1234',
    );
    _currentUser = updated;
    return updated;
  }

  @override
  Future<List<AdListing>> fetchListings({
    AdCategory? category,
    String? governorate,
    String? query,
    bool includeSold = true,
  }) async {
    return _listings.where((ad) {
      if (ad.status == 'hidden') return false;
      if (!includeSold && ad.isSold) return false;
      if (category != null && ad.category != category) return false;
      if (governorate != null &&
          governorate.isNotEmpty &&
          ad.governorate != governorate) {
        return false;
      }
      if (query != null && query.trim().isNotEmpty) {
        final q = query.trim().toLowerCase();
        return ad.title.toLowerCase().contains(q) ||
            ad.description.toLowerCase().contains(q) ||
            ad.neighborhood.toLowerCase().contains(q) ||
            ad.governorate.toLowerCase().contains(q);
      }
      return true;
    }).toList();
  }

  @override
  Future<List<AdListing>> fetchMyListings(String userId) async {
    return _listings.where((e) => e.sellerId == userId).toList();
  }

  @override
  Future<AdListing> createListing({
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
    final user = _currentUser;
    if (user == null) {
      throw const ShopyException('يرجى تسجيل الدخول لنشر إعلان');
    }
    final ad = AdListing(
      id: _uuid.v4(),
      sellerId: user.id,
      sellerName: user.fullName,
      sellerPhone: user.phone,
      title: title.trim(),
      description: description.trim(),
      category: category,
      priceSyp: priceSyp,
      negotiable: negotiable,
      governorate: governorate,
      neighborhood: neighborhood.trim(),
      condition: condition,
      specs: specs,
      imageUrls: const [],
      showPhone: showPhone,
      status: 'active',
      viewsCount: 1,
      createdAt: DateTime.now(),
    );
    _listings.insert(0, ad);
    return ad;
  }

  @override
  Future<void> updateListingStatus(String listingId, String status) async {
    final idx = _listings.indexWhere((e) => e.id == listingId);
    if (idx != -1) {
      _listings[idx] = _listings[idx].copyWith(status: status);
    }
  }

  @override
  Future<void> updateListingPrice(String listingId, int newPriceSyp) async {
    final idx = _listings.indexWhere((e) => e.id == listingId);
    if (idx != -1) {
      _listings[idx] = _listings[idx].copyWith(priceSyp: newPriceSyp);
    }
  }

  @override
  Future<void> setListingFeatured(
    String listingId, {
    required bool featured,
    DateTime? until,
  }) async {
    final idx = _listings.indexWhere((e) => e.id == listingId);
    if (idx != -1) {
      _listings[idx] = _listings[idx].copyWith(
        isFeatured: featured,
        featuredUntil: featured ? until : null,
        clearFeaturedUntil: !featured,
      );
    }
  }

  @override
  Future<void> deleteListing(String listingId) async {
    _listings.removeWhere((e) => e.id == listingId);
  }

  @override
  Future<void> incrementViews(String listingId) async {
    final idx = _listings.indexWhere((e) => e.id == listingId);
    if (idx != -1) {
      _listings[idx] = _listings[idx].copyWith(
        viewsCount: _listings[idx].viewsCount + 1,
      );
    }
  }

  @override
  Future<Set<String>> fetchFavoriteIds(String userId) async {
    return Set<String>.from(_favorites[userId] ?? const {});
  }

  @override
  Future<bool> toggleFavorite(String userId, String listingId) async {
    final set = _favorites.putIfAbsent(userId, () => <String>{});
    if (set.contains(listingId)) {
      set.remove(listingId);
      return false;
    } else {
      set.add(listingId);
      return true;
    }
  }

  @override
  Future<List<ChatConversation>> fetchConversations(String userId) async {
    return _conversations
        .where((c) => c.buyerId == userId || c.sellerId == userId)
        .toList()
      ..sort((a, b) => b.lastMessageAt.compareTo(a.lastMessageAt));
  }

  @override
  Future<ChatConversation> getOrCreateConversation({
    required AdListing listing,
    required UserProfile buyer,
  }) async {
    final existing = _conversations.where(
      (c) =>
          c.listingId == listing.id &&
          c.buyerId == buyer.id &&
          c.sellerId == listing.sellerId,
    );
    if (existing.isNotEmpty) return existing.first;

    final conv = ChatConversation(
      id: _uuid.v4(),
      listingId: listing.id,
      listingTitle: listing.title,
      buyerId: buyer.id,
      sellerId: listing.sellerId,
      otherUserId: listing.sellerId,
      otherUserName: listing.sellerName,
      otherUserPhone: listing.sellerPhone,
      lastMessage: '',
      lastMessageAt: DateTime.now(),
    );
    _conversations.insert(0, conv);
    _messages[conv.id] = [];
    return conv;
  }

  @override
  Future<List<ChatMessage>> fetchMessages(String conversationId) async {
    return List<ChatMessage>.from(_messages[conversationId] ?? const []);
  }

  @override
  Future<ChatMessage> sendMessage({
    required String conversationId,
    required String senderId,
    required String body,
  }) async {
    final msg = ChatMessage(
      id: _uuid.v4(),
      conversationId: conversationId,
      senderId: senderId,
      body: body.trim(),
      createdAt: DateTime.now(),
    );
    _messages.putIfAbsent(conversationId, () => []).add(msg);
    final idx = _conversations.indexWhere((c) => c.id == conversationId);
    if (idx != -1) {
      final old = _conversations[idx];
      _conversations[idx] = ChatConversation(
        id: old.id,
        listingId: old.listingId,
        listingTitle: old.listingTitle,
        buyerId: old.buyerId,
        sellerId: old.sellerId,
        otherUserId: old.otherUserId,
        otherUserName: old.otherUserName,
        otherUserPhone: old.otherUserPhone,
        lastMessage: msg.body,
        lastMessageAt: msg.createdAt,
      );
    }
    return msg;
  }

  @override
  Stream<List<ChatMessage>> watchMessages(String conversationId) async* {
    yield List<ChatMessage>.from(_messages[conversationId] ?? const []);
  }

  @override
  Future<Set<String>> fetchBlockedUserIds(String userId) async {
    return Set<String>.from(_blocked[userId] ?? const {});
  }

  @override
  Future<void> blockUser(String blockerId, String blockedId) async {
    _blocked.putIfAbsent(blockerId, () => <String>{}).add(blockedId);
  }

  @override
  Future<void> unblockUser(String blockerId, String blockedId) async {
    _blocked[blockerId]?.remove(blockedId);
  }

  @override
  Future<void> submitReport({
    required String reporterId,
    String? listingId,
    String? reportedUserId,
    required String reason,
    String details = '',
  }) async {
    _reports.insert(
      0,
      ContentReport(
        id: _uuid.v4(),
        reporterId: reporterId,
        listingId: listingId,
        reportedUserId: reportedUserId,
        reason: reason,
        details: details,
        createdAt: DateTime.now(),
      ),
    );
  }

  @override
  Future<List<ContentReport>> fetchPendingReports() async {
    return _reports.where((r) => r.status == 'pending').toList();
  }

  @override
  Future<void> resolveReport(String reportId, String status) async {
    final idx = _reports.indexWhere((r) => r.id == reportId);
    if (idx != -1) {
      final old = _reports[idx];
      _reports[idx] = ContentReport(
        id: old.id,
        reporterId: old.reporterId,
        listingId: old.listingId,
        reportedUserId: old.reportedUserId,
        reason: old.reason,
        details: old.details,
        status: status,
        createdAt: old.createdAt,
      );
    }
  }

  @override
  Future<List<PromoBanner>> fetchBanners({bool includeAll = false}) async {
    return includeAll
        ? List.of(_banners)
        : _banners.where((b) => b.isLive).toList();
  }

  @override
  Future<PromoBanner> createBanner({
    required String title,
    required String actionUrl,
    required Uint8List imageBytes,
    DateTime? expiresAt,
  }) async {
    final banner = PromoBanner(
      id: _uuid.v4(),
      title: title.trim(),
      imageUrl: '',
      actionUrl: actionUrl.trim(),
      isActive: true,
      expiresAt: expiresAt,
      createdAt: DateTime.now(),
    );
    _banners.insert(0, banner);
    return banner;
  }

  @override
  Future<void> toggleBannerActive(String bannerId, bool active) async {
    final idx = _banners.indexWhere((b) => b.id == bannerId);
    if (idx != -1) {
      _banners[idx] = _banners[idx].copyWith(isActive: active);
    }
  }

  @override
  Future<void> deleteBanner(String bannerId) async {
    _banners.removeWhere((b) => b.id == bannerId);
  }

  @override
  Future<String> fetchSupportWhatsapp() async => _supportWhatsapp;

  @override
  Future<void> updateSupportWhatsapp(String phone) async {
    _supportWhatsapp = phone.trim();
  }
}
