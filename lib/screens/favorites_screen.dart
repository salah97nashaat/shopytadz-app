import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';
import '../state/app_controller.dart';
import '../widgets/listing_card.dart';
import 'auth_screen.dart';
import 'listing_detail_screen.dart';

class FavoritesScreen extends StatelessWidget {
  final AppController controller;
  const FavoritesScreen({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (!controller.isLoggedIn) {
      return Scaffold(
        appBar: AppBar(title: const Text('المفضلة')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.favorite_border_rounded,
                  size: 62,
                  color: AppTheme.primary.withValues(alpha: 0.7),
                ),
                const SizedBox(height: 14),
                const Text(
                  'سجّل دخولك لحفظ الإعلانات التي تهمك في المفضلة',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 18),
                FilledButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => AuthScreen(controller: controller),
                      ),
                    );
                  },
                  child: const Text('تسجيل الدخول'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final favs = controller.favoriteListings;

    return Scaffold(
      appBar: AppBar(title: const Text('المفضلة')),
      body: favs.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.favorite_outline_rounded,
                      size: 56,
                      color: theme.colorScheme.onSurfaceVariant
                          .withValues(alpha: 0.45),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'قائمة المفضلة فارغة',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'اضغط على رمز القلب على أي إعلان لحفظه والرجوع إليه لاحقاً.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: favs.length,
              itemBuilder: (_, idx) {
                final ad = favs[idx];
                return ListingCard(
                  listing: ad,
                  isFavorite: true,
                  onFavoriteTap: () => controller.toggleFavorite(ad.id),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ListingDetailScreen(
                          controller: controller,
                          listing: ad,
                        ),
                      ),
                    );
                  },
                );
              },
            ),
    );
  }
}
