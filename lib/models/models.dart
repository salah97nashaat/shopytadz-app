import '../core/constants/syria_data.dart';

class UserProfile {
  final String id;
  final String fullName;
  final String phone; // Normalized +9639xxxxxxxx
  final String governorate;
  final String role; // 'user' | 'admin'
  final DateTime createdAt;

  const UserProfile({
    required this.id,
    required this.fullName,
    required this.phone,
    this.governorate = 'دمشق',
    this.role = 'user',
    required this.createdAt,
  });

  bool get isAdmin => role == 'admin';

  UserProfile copyWith({
    String? fullName,
    String? phone,
    String? governorate,
    String? role,
  }) {
    return UserProfile(
      id: id,
      fullName: fullName ?? this.fullName,
      phone: phone ?? this.phone,
      governorate: governorate ?? this.governorate,
      role: role ?? this.role,
      createdAt: createdAt,
    );
  }

  factory UserProfile.fromMap(Map<String, dynamic> map) {
    return UserProfile(
      id: map['id']?.toString() ?? '',
      fullName: map['full_name']?.toString() ?? 'مستخدم',
      phone: map['phone']?.toString() ?? '',
      governorate: map['governorate']?.toString() ?? 'دمشق',
      role: map['role']?.toString() ?? 'user',
      createdAt:
          DateTime.tryParse(map['created_at']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}

class AdListing {
  final String id;
  final String sellerId;
  final String sellerName;
  final String sellerPhone;
  final String title;
  final String description;
  final AdCategory category;
  final int priceSyp;
  final bool negotiable;
  final String governorate;
  final String neighborhood;
  final String condition;
  final Map<String, String> specs;
  final List<String> imageUrls;
  final bool showPhone;
  final String status; // 'active' | 'sold' | 'hidden'
  final bool isFeatured;
  final DateTime? featuredUntil;
  final int viewsCount;
  final DateTime createdAt;

  const AdListing({
    required this.id,
    required this.sellerId,
    required this.sellerName,
    required this.sellerPhone,
    required this.title,
    required this.description,
    required this.category,
    required this.priceSyp,
    this.negotiable = false,
    required this.governorate,
    this.neighborhood = '',
    this.condition = '',
    this.specs = const {},
    this.imageUrls = const [],
    this.showPhone = true,
    this.status = 'active',
    this.isFeatured = false,
    this.featuredUntil,
    this.viewsCount = 0,
    required this.createdAt,
  });

  bool get isSold => status == 'sold';
  bool get isActive => status == 'active';
  bool get isActivelyFeatured =>
      isFeatured &&
      (featuredUntil == null || featuredUntil!.isAfter(DateTime.now()));

  AdListing copyWith({
    String? title,
    String? description,
    int? priceSyp,
    bool? negotiable,
    String? governorate,
    String? neighborhood,
    String? condition,
    Map<String, String>? specs,
    List<String>? imageUrls,
    bool? showPhone,
    String? status,
    bool? isFeatured,
    DateTime? featuredUntil,
    bool clearFeaturedUntil = false,
    int? viewsCount,
  }) {
    return AdListing(
      id: id,
      sellerId: sellerId,
      sellerName: sellerName,
      sellerPhone: sellerPhone,
      title: title ?? this.title,
      description: description ?? this.description,
      category: category,
      priceSyp: priceSyp ?? this.priceSyp,
      negotiable: negotiable ?? this.negotiable,
      governorate: governorate ?? this.governorate,
      neighborhood: neighborhood ?? this.neighborhood,
      condition: condition ?? this.condition,
      specs: specs ?? this.specs,
      imageUrls: imageUrls ?? this.imageUrls,
      showPhone: showPhone ?? this.showPhone,
      status: status ?? this.status,
      isFeatured: isFeatured ?? this.isFeatured,
      featuredUntil:
          clearFeaturedUntil ? null : (featuredUntil ?? this.featuredUntil),
      viewsCount: viewsCount ?? this.viewsCount,
      createdAt: createdAt,
    );
  }

  factory AdListing.fromMap(Map<String, dynamic> map) {
    final seller = map['profiles'] as Map<String, dynamic>?;
    final rawSpecs = map['specs'];
    final parsedSpecs = <String, String>{};
    if (rawSpecs is Map) {
      for (final entry in rawSpecs.entries) {
        if (entry.value != null && entry.value.toString().trim().isNotEmpty) {
          parsedSpecs[entry.key.toString()] = entry.value.toString();
        }
      }
    }
    final rawImages = map['image_urls'];
    final images = rawImages is List
        ? rawImages.map((e) => e.toString()).where((e) => e.isNotEmpty).toList()
        : <String>[];

    return AdListing(
      id: map['id']?.toString() ?? '',
      sellerId: map['seller_id']?.toString() ?? '',
      sellerName: seller?['full_name']?.toString() ?? 'بائع',
      sellerPhone: seller?['phone']?.toString() ?? '',
      title: map['title']?.toString() ?? '',
      description: map['description']?.toString() ?? '',
      category: AdCategory.fromId(map['category']?.toString() ?? ''),
      priceSyp: (map['price_syp'] as num?)?.toInt() ?? 0,
      negotiable: map['negotiable'] == true,
      governorate: map['governorate']?.toString() ?? 'دمشق',
      neighborhood: map['neighborhood']?.toString() ?? '',
      condition: map['condition']?.toString() ?? '',
      specs: parsedSpecs,
      imageUrls: images,
      showPhone: map['show_phone'] != false,
      status: map['status']?.toString() ?? 'active',
      isFeatured: map['is_featured'] == true,
      featuredUntil: map['featured_until'] != null
          ? DateTime.tryParse(map['featured_until'].toString())
          : null,
      viewsCount: (map['views_count'] as num?)?.toInt() ?? 0,
      createdAt:
          DateTime.tryParse(map['created_at']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}

class ChatConversation {
  final String id;
  final String? listingId;
  final String listingTitle;
  final String buyerId;
  final String sellerId;
  final String otherUserId;
  final String otherUserName;
  final String otherUserPhone;
  final String lastMessage;
  final DateTime lastMessageAt;

  const ChatConversation({
    required this.id,
    this.listingId,
    required this.listingTitle,
    required this.buyerId,
    required this.sellerId,
    required this.otherUserId,
    required this.otherUserName,
    required this.otherUserPhone,
    required this.lastMessage,
    required this.lastMessageAt,
  });
}

class ChatMessage {
  final String id;
  final String conversationId;
  final String senderId;
  final String body;
  final DateTime createdAt;

  const ChatMessage({
    required this.id,
    required this.conversationId,
    required this.senderId,
    required this.body,
    required this.createdAt,
  });

  factory ChatMessage.fromMap(Map<String, dynamic> map) {
    return ChatMessage(
      id: map['id']?.toString() ?? '',
      conversationId: map['conversation_id']?.toString() ?? '',
      senderId: map['sender_id']?.toString() ?? '',
      body: map['body']?.toString() ?? '',
      createdAt:
          DateTime.tryParse(map['created_at']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}

class ContentReport {
  final String id;
  final String reporterId;
  final String? listingId;
  final String? reportedUserId;
  final String reason;
  final String details;
  final String status;
  final DateTime createdAt;

  const ContentReport({
    required this.id,
    required this.reporterId,
    this.listingId,
    this.reportedUserId,
    required this.reason,
    this.details = '',
    this.status = 'pending',
    required this.createdAt,
  });

  factory ContentReport.fromMap(Map<String, dynamic> map) {
    return ContentReport(
      id: map['id']?.toString() ?? '',
      reporterId: map['reporter_id']?.toString() ?? '',
      listingId: map['listing_id']?.toString(),
      reportedUserId: map['reported_user_id']?.toString(),
      reason: map['reason']?.toString() ?? '',
      details: map['details']?.toString() ?? '',
      status: map['status']?.toString() ?? 'pending',
      createdAt:
          DateTime.tryParse(map['created_at']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}

class PromoBanner {
  final String id;
  final String title;
  final String imageUrl;
  final String actionUrl;
  final bool isActive;
  final DateTime? expiresAt;
  final int sortOrder;
  final DateTime createdAt;

  const PromoBanner({
    required this.id,
    this.title = '',
    required this.imageUrl,
    this.actionUrl = '',
    this.isActive = true,
    this.expiresAt,
    this.sortOrder = 0,
    required this.createdAt,
  });

  bool get isExpired =>
      expiresAt != null && expiresAt!.isBefore(DateTime.now());

  bool get isLive => isActive && !isExpired;

  PromoBanner copyWith({
    String? title,
    String? actionUrl,
    bool? isActive,
    DateTime? expiresAt,
  }) {
    return PromoBanner(
      id: id,
      title: title ?? this.title,
      imageUrl: imageUrl,
      actionUrl: actionUrl ?? this.actionUrl,
      isActive: isActive ?? this.isActive,
      expiresAt: expiresAt ?? this.expiresAt,
      sortOrder: sortOrder,
      createdAt: createdAt,
    );
  }

  factory PromoBanner.fromMap(Map<String, dynamic> map) {
    return PromoBanner(
      id: map['id']?.toString() ?? '',
      title: map['title']?.toString() ?? '',
      imageUrl: map['image_url']?.toString() ?? '',
      actionUrl: map['action_url']?.toString() ?? '',
      isActive: map['is_active'] != false,
      expiresAt: map['expires_at'] != null
          ? DateTime.tryParse(map['expires_at'].toString())
          : null,
      sortOrder: (map['sort_order'] as num?)?.toInt() ?? 0,
      createdAt:
          DateTime.tryParse(map['created_at']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}
