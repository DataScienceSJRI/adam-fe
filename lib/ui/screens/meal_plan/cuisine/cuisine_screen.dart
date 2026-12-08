import 'package:flutter/material.dart';

import '../../../../data/models/swap_outside_food_result_model.dart';
import '../../../../data/save_week_count_outside_food.dart';
import 'cuisine_dishes_screen.dart';

class CuisineSelectionScreen extends StatefulWidget {
  final ValueChanged<String>? onCuisineSelected;

  const CuisineSelectionScreen({super.key, this.onCuisineSelected});

  static const Color green = Color(0xFF174C36);
  static const Color cream = Color(0xFFFAF8F2);
  static const Color ink = Color(0xFF202820);
  static const Color muted = Color(0xFF777C73);

  static const List<Map<String, String>> cuisines = [
    {
      'name': 'South Indian',
      'subtitle': 'Choose steamed or low-oil dishes.',
      'image':
          'https://images.unsplash.com/photo-1668236543090-82eba5ee5976?auto=format&fit=crop&w=800&q=85',
    },
    {
      'name': 'North Indian',
      'subtitle': 'Choose vegetable-based, non-creamy dishes.',
      'image':
          'https://images.unsplash.com/photo-1585937421612-70a008356fbe?auto=format&fit=crop&w=800&q=85',
    },
    {
      'name': 'Indo Chinese',
      'subtitle': 'Choose dishes with less oil, salt and sauce.',
      'image':
          'https://images.unsplash.com/photo-1585032226651-759b368d7246?auto=format&fit=crop&w=800&q=85',
    },
    {
      'name': 'Continental',
      'subtitle': 'Choose grilled foods and lighter dressings.',
      'image':
          'https://images.unsplash.com/photo-1473093295043-cdd812d0e601?auto=format&fit=crop&w=800&q=85',
    },
  ];

  @override
  State<CuisineSelectionScreen> createState() => _CuisineSelectionScreenState();
}

class _CuisineSelectionScreenState extends State<CuisineSelectionScreen> {
  static const Color green = CuisineSelectionScreen.green;
  static const Color cream = CuisineSelectionScreen.cream;
  static const Color ink = CuisineSelectionScreen.ink;
  static const Color muted = CuisineSelectionScreen.muted;

  int? _savedCount; // from SharedPreferences
  SwapResult? _swap; // latest live response (has the limit)

  @override
  void initState() {
    super.initState();
    SwapCountStore.load().then((c) {
      if (c != null && mounted) setState(() => _savedCount = c);
    });
  }

  Future<void> _openCuisine(String cuisineType) async {
    debugPrint('🍽️ Selected cuisine: $cuisineType');
    widget.onCuisineSelected?.call(cuisineType);

    // CuisineDishesScreen should do Navigator.pop(context, result)
    // with the SwapResult after a successful swap.
    final result = await Navigator.push<SwapResult>(
      context,
      MaterialPageRoute(
        builder: (_) => CuisineDishesScreen(cuisineType: cuisineType),
      ),
    );

    if (result != null && mounted) {
      setState(() {
        _swap = result;
        _savedCount = result.weekCount;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final cuisines = CuisineSelectionScreen.cuisines;
    final count = _swap?.weekCount ?? _savedCount;
    final limit = _swap?.weekLimit ?? 0;

    return Scaffold(
      backgroundColor: cream,
      body: SafeArea(
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                child: Row(
                  children: [
                    _CircleButton(
                      icon: Icons.arrow_back_rounded,
                      onTap: () {
                        if (Navigator.canPop(context)) {
                          Navigator.pop(context);
                        }
                      },
                    ),
                    const Spacer(),
                    const Icon(Icons.spa_rounded, size: 19, color: green),
                    const SizedBox(width: 7),
                    const Text(
                      'Choose wisely, eat mindfully',
                      style: TextStyle(
                        color: green,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.1,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(22, 30, 22, 22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Eating out?',
                      style: TextStyle(
                        fontSize: 34,
                        height: 1.12,
                        letterSpacing: -1.3,
                        fontWeight: FontWeight.w500,
                        color: ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'Make a healthier choice.',
                      style: TextStyle(
                        fontSize: 34,
                        height: 1.15,
                        letterSpacing: -1.5,
                        fontWeight: FontWeight.w800,
                        color: green,
                      ),
                    ),
                    const SizedBox(height: 23),

                    if (count != null) ...[
                      _WeekCountBanner(count: count, limit: limit),
                      const SizedBox(height: 23),
                    ],

                    Row(
                      children: [
                        const Text(
                          'Choose a cuisine',
                          style: TextStyle(
                            color: ink,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.4,
                          ),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE8EEE4),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '${cuisines.length.toString().padLeft(2, '0')} CUISINES',
                            style: const TextStyle(
                              color: green,
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.7,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    const Text(
                      'Limit outside food and choose healthier options',
                      style: TextStyle(fontSize: 12, color: muted),
                    ),
                    const SizedBox(height: 17),
                  ],
                ),
              ),
            ),

            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              sliver: SliverGrid(
                delegate: SliverChildBuilderDelegate((context, index) {
                  final cuisine = cuisines[index];

                  return _CuisineCard(
                    name: cuisine['name']!,
                    subtitle: cuisine['subtitle']!,
                    imageUrl: cuisine['image']!,
                    onTap: () => _openCuisine(cuisine['name']!),
                  );
                }, childCount: cuisines.length),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 13,
                  mainAxisSpacing: 15,
                  childAspectRatio: 0.76,
                ),
              ),
            ),

            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(22, 25, 22, 28),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.favorite_rounded,
                      color: Color(0xFFB56A4B),
                      size: 15,
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        'Eat out occasionally. Choose healthy. Control portions.',
                        style: TextStyle(
                          color: Colors.brown.shade500,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.1,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Shows "N this week" when the limit is unknown,
/// or "N / limit" with a progress bar when it is known.
class _WeekCountBanner extends StatelessWidget {
  final int count;
  final int limit;

  const _WeekCountBanner({required this.count, required this.limit});

  @override
  Widget build(BuildContext context) {
    final hasLimit = limit > 0;
    final reached = hasLimit && count >= limit;
    final color = reached ? Colors.red.shade700 : CuisineSelectionScreen.green;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFECE9E0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Outside food this week',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              Text(
                hasLimit ? '$count / $limit' : '$count this week',
                style: TextStyle(color: color, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          if (hasLimit) ...[
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: (count / limit).clamp(0.0, 1.0),
                minHeight: 8,
                color: color,
                backgroundColor: Colors.grey.shade200,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              reached
                  ? 'Weekly limit reached'
                  : '${limit - count} left this week',
              style: TextStyle(fontSize: 12, color: color),
            ),
          ],
        ],
      ),
    );
  }
}

class _CircleButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _CircleButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Container(
          height: 43,
          width: 43,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: const Color(0xFFECE9E0)),
          ),
          child: Icon(icon, color: CuisineSelectionScreen.green, size: 20),
        ),
      ),
    );
  }
}

class _CuisineCard extends StatelessWidget {
  final String name;
  final String subtitle;
  final String imageUrl;
  final VoidCallback onTap;

  const _CuisineCard({
    required this.name,
    required this.subtitle,
    required this.imageUrl,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(23),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.network(
              imageUrl,
              fit: BoxFit.cover,
              loadingBuilder: (context, child, progress) {
                if (progress == null) return child;

                return Container(
                  color: const Color(0xFFEAECE3),
                  alignment: Alignment.center,
                  child: const SizedBox(
                    height: 24,
                    width: 24,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: CuisineSelectionScreen.green,
                    ),
                  ),
                );
              },
              errorBuilder: (context, error, stackTrace) {
                return Container(
                  color: const Color(0xFFEAECE3),
                  alignment: Alignment.center,
                  child: const Icon(
                    Icons.restaurant_rounded,
                    size: 38,
                    color: CuisineSelectionScreen.green,
                  ),
                );
              },
            ),

            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: [0.0, 0.28, 0.57, 1.0],
                  colors: [
                    Color(0x18000000),
                    Color(0x00000000),
                    Color(0x65000000),
                    Color(0xEF000000),
                  ],
                ),
              ),
            ),

            Positioned(
              left: 13,
              right: 12,
              bottom: 14,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      height: 1.15,
                      letterSpacing: -0.35,
                      fontWeight: FontWeight.w800,
                      shadows: [
                        Shadow(
                          color: Colors.black26,
                          blurRadius: 8,
                          offset: Offset(0, 2),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFFF1F0E9),
                      fontSize: 10,
                      height: 1.4,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Text(
                        'View options',
                        style: TextStyle(
                          color: Color(0xFFD7E9C9),
                          fontSize: 9,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1,
                        ),
                      ),
                      const Spacer(),
                      Container(
                        height: 29,
                        width: 29,
                        decoration: const BoxDecoration(
                          color: Color(0xFFF5F3EA),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.arrow_forward_rounded,
                          size: 16,
                          color: CuisineSelectionScreen.green,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
