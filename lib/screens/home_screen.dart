import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/constants/syria_data.dart';
import '../core/theme/app_theme.dart';
import '../models/models.dart';
import '../state/app_controller.dart';
import '../widgets/listing_card.dart';
import 'auth_screen.dart';
import 'listing_detail_screen.dart';

class HomeScreen extends StatefulWidget {
  final AppController controller;
  const HomeScreen({super.key, required this.controller});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _openGovernorateSheet() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) {
        final selected = widget.controller.selectedGovernorate;
        return SafeArea(
          child: SizedBox(
            height: MediaQuery.of(ctx).size.height * 0.65,
            child: Column(
              children: [
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20, vertical: 6),
                  child: Row(
                    children: [
                      Icon(Icons.location_city_rounded, color: AppTheme.primary),
                      SizedBox(width: 8),
                      Text(
                        'اختر المحافظة',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(),
                Expanded(
                  child: ListView(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.public_rounded),
                        title: const Text(
                          'كل المحافظات السورية',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        trailing: selected == null
                            ? const Icon(
                                Icons.check_circle_rounded,
                                color: AppTheme.primary,
                              )
                            : null,
                        onTap: () {
                          Navigator.pop(ctx);
                          widget.controller.setGovernorate(null);
                        },
                      ),
                      ...syrianGovernorates.map((gov) {
                        final isSel = selected == gov;
                        return ListTile(
                          leading: Icon(
                            Icons.location_on_outlined,
                            color: isSel ? AppTheme.primary : null,
                          ),
                          title: Text(
                            gov,
                            style: TextStyle(
                              fontWeight:
                                  isSel ? FontWeight.w700 : FontWeight.w500,
                            ),
                          ),
                          trailing: isSel
                              ? const Icon(
                                  Icons.check_circle_rounded,
                                  color: AppTheme.primary,
                                )
                              : null,
                          onTap: () {
                            Navigator.pop(ctx);
                            widget.controller.setGovernorate(gov);
                          },
                        );
                      }),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _handleFavorite(AdListing ad) async {
    if (!widget.controller.isLoggedIn) {
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => AuthScreen(controller: widget.controller),
        ),
      );
      return;
    }
    await widget.controller.toggleFavorite(ad.id);
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final listings = c.visibleListings;
    final hasFilter = c.selectedCategory != null ||
        c.selectedGovernorate != null ||
        c.searchQuery.isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.asset(
                'assets/images/logo.png',
                width: 34,
                height: 34,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(width: 10),
            const Text(
              'ShopyTadz',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(left: 12),
            child: ActionChip(
              avatar: const Icon(
                Icons.location_on_rounded,
                size: 16,
                color: AppTheme.primary,
              ),
              label: Text(
                c.selectedGovernorate ?? 'كل سوريا',
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              backgroundColor:
                  isDark ? const Color(0xFF1D2E28) : AppTheme.softMint,
              side: BorderSide.none,
              onPressed: _openGovernorateSheet,
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          await Future.wait([
            c.refreshListings(),
            c.refreshBanners(),
          ]);
        },
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            // Search Bar
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                child: TextField(
                  controller: _searchCtrl,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (v) => c.setSearchQuery(v),
                  onChanged: (v) {
                    if (v.isEmpty && c.searchQuery.isNotEmpty) {
                      c.setSearchQuery('');
                    }
                  },
                  decoration: InputDecoration(
                    hintText: 'ابحث عن شقة، سيارة، هاتف، وظيفة...',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _searchCtrl.text.isNotEmpty ||
                            c.searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.close_rounded),
                            onPressed: () {
                              _searchCtrl.clear();
                              c.setSearchQuery('');
                            },
                          )
                        : null,
                  ),
                ),
              ),
            ),

            // Demo mode info banner (only shown before Supabase keys are added)
            if (c.isDemoMode)
              SliverToBoxAdapter(
                child: Container(
                  margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.navy.withValues(alpha: isDark ? 0.35 : 0.08),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppTheme.navy.withValues(alpha: 0.2),
                    ),
                  ),
                  child: const Row(
                    children: [
                      Icon(
                        Icons.info_outline_rounded,
                        size: 18,
                        color: AppTheme.navy,
                      ),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'وضع المعاينة التجريبي — اربط Supabase في app_config.dart للتشغيل الفعلي.',
                          style: TextStyle(fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

            // Admin-managed banners (hidden completely when 0 active banners)
            if (c.liveBanners.isNotEmpty)
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 146,
                  child: PageView.builder(
                    controller: PageController(viewportFraction: 0.92),
                    itemCount: c.liveBanners.length,
                    itemBuilder: (_, idx) {
                      final banner = c.liveBanners[idx];
                      return Padding(
                        padding: const EdgeInsets.fromLTRB(4, 2, 4, 8),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(18),
                          onTap: () async {
                            final link = banner.actionUrl.trim();
                            if (link.isEmpty) return;
                            final uri = Uri.tryParse(link);
                            if (uri != null && await canLaunchUrl(uri)) {
                              await launchUrl(
                                uri,
                                mode: LaunchMode.externalApplication,
                              );
                            }
                          },
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(18),
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                CachedNetworkImage(
                                  imageUrl: banner.imageUrl,
                                  fit: BoxFit.cover,
                                ),
                                if (banner.title.isNotEmpty)
                                  Positioned(
                                    bottom: 0,
                                    left: 0,
                                    right: 0,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 8,
                                      ),
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          begin: Alignment.bottomCenter,
                                          end: Alignment.topCenter,
                                          colors: [
                                            Colors.black.withValues(alpha: 0.65),
                                            Colors.transparent,
                                          ],
                                        ),
                                      ),
                                      child: Text(
                                        banner.title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w700,
                                          fontSize: 13.5,
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),

            // 6 Categories Grid (clean, no ad banner)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Text(
                          'الأقسام',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const Spacer(),
                        if (hasFilter)
                          TextButton.icon(
                            onPressed: () {
                              _searchCtrl.clear();
                              c.clearFilters();
                            },
                            icon: const Icon(Icons.filter_alt_off_rounded,
                                size: 17),
                            label: const Text('مسح الفلتر'),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: AdCategory.values.length,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 3,
                        mainAxisSpacing: 10,
                        crossAxisSpacing: 10,
                        childAspectRatio: 1.05,
                      ),
                      itemBuilder: (_, idx) {
                        final cat = AdCategory.values[idx];
                        final selected = c.selectedCategory == cat;
                        return InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () => c.setCategory(selected ? null : cat),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: selected
                                  ? cat.color
                                  : (isDark
                                      ? const Color(0xFF15201D)
                                      : Colors.white),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: selected
                                    ? cat.color
                                    : (isDark
                                        ? const Color(0xFF233530)
                                        : const Color(0xFFE5ECE9)),
                              ),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: selected
                                        ? Colors.white.withValues(alpha: 0.22)
                                        : cat.color.withValues(
                                            alpha: isDark ? 0.22 : 0.11,
                                          ),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Icon(
                                    cat.icon,
                                    size: 22,
                                    color: selected ? Colors.white : cat.color,
                                  ),
                                ),
                                const SizedBox(height: 7),
                                Text(
                                  cat.label,
                                  textAlign: TextAlign.center,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    height: 1.2,
                                    color: selected
                                        ? Colors.white
                                        : theme.colorScheme.onSurface,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),

            // Section Title
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Row(
                  children: [
                    Text(
                      c.selectedCategory != null
                          ? 'إعلانات ${c.selectedCategory!.label}'
                          : 'أحدث الإعلانات',
                      style: const TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.primary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '${listings.length}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Listings List
            if (c.loadingListings)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: Center(child: CircularProgressIndicator()),
              )
            else if (listings.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.search_off_rounded,
                          size: 56,
                          color: theme.colorScheme.onSurfaceVariant
                              .withValues(alpha: 0.5),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'لا توجد إعلانات مطابقة حالياً',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'جرّب تغيير القسم أو المحافظة أو كن أول من ينشر إعلاناً!',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                sliver: SliverList.builder(
                  itemCount: listings.length,
                  itemBuilder: (_, idx) {
                    final ad = listings[idx];
                    return ListingCard(
                      listing: ad,
                      isFavorite: c.isFavorite(ad.id),
                      onFavoriteTap: () => _handleFavorite(ad),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ListingDetailScreen(
                              controller: c,
                              listing: ad,
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}
