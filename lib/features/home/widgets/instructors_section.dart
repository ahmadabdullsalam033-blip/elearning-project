import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../core/theme/app_colors.dart';

class InstructorsSection extends StatelessWidget {
  const InstructorsSection({super.key});

  @override
  Widget build(BuildContext context) {
    final locale = context.watch<LocaleProvider>();

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .where('isInstructor', isEqualTo: true)
          .snapshots(),
      builder: (context, snap) {
        if (!snap.hasData || snap.data!.docs.isEmpty) return const SizedBox();
        final activeDocs = snap.data!.docs.where((d) {
          final data = d.data() as Map<String, dynamic>;
          return data['disabled'] != true;
        }).toList();
        if (activeDocs.isEmpty) return const SizedBox();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  locale.isKurdish ? 'مامۆستا' : locale.isArabic ? 'المدرسون' : 'Instructors',
                  style: const TextStyle(
                      fontSize: 20, fontWeight: FontWeight.bold),
                ),
                TextButton(
                  onPressed: () {},
                  child: Text(
                    locale.isKurdish ? 'بینینی زیادەتر' : locale.isArabic ? 'عرض المزيد' : 'See more',
                    style: const TextStyle(color: AppColors.primary),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 180,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: activeDocs.length,
                itemBuilder: (context, index) {
                  final doc = activeDocs[index];
                  final data = doc.data() as Map<String, dynamic>;
                  final name = data['name'] ?? '';
                  final photo = data['photo'] ?? '';
                  final rating = data['rating'] ?? 0.0;

                  return TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0.0, end: 1.0),
                    duration: Duration(milliseconds: 400 + index * 100),
                    curve: Curves.easeOut,
                    builder: (ctx, val, child) => Opacity(
                        opacity: val,
                        child: Transform.translate(
                            offset: Offset(30 * (1 - val), 0),
                            child: child)),
                    child: GestureDetector(
                      onTap: () => context.go('/instructor-courses/' + doc.id),
                      child: Container(
                        width: 130, height: 170,
                        margin: const EdgeInsets.only(right: 12),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.15),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              // Full photo background
                              photo.isNotEmpty
                                  ? Image.network(
                                      photo,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, __, ___) =>
                                          Container(
                                            decoration: const BoxDecoration(
                                              gradient: LinearGradient(
                                                begin: Alignment.topCenter,
                                                end: Alignment.bottomCenter,
                                                colors: [
                                                  AppColors.primaryDark,
                                                  AppColors.primary,
                                                ],
                                              ),
                                            ),
                                            child: const Icon(Icons.person,
                                                color: Colors.white54,
                                                size: 80),
                                          ),
                                    )
                                  : Container(
                                      decoration: const BoxDecoration(
                                        gradient: LinearGradient(
                                          begin: Alignment.topCenter,
                                          end: Alignment.bottomCenter,
                                          colors: [
                                            AppColors.primaryDark,
                                            AppColors.primary,
                                          ],
                                        ),
                                      ),
                                      child: const Icon(Icons.person,
                                          color: Colors.white54, size: 80),
                                    ),

                              // Dark gradient overlay at bottom
                              Positioned.fill(
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [
                                        Colors.transparent,
                                        Colors.transparent,
                                        Colors.black.withOpacity(0.5),
                                        Colors.black.withOpacity(0.85),
                                      ],
                                      stops: const [0.0, 0.4, 0.7, 1.0],
                                    ),
                                  ),
                                ),
                              ),

                              // Name and rating at bottom
                              Positioned(
                                bottom: 12,
                                left: 10,
                                right: 10,
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      name,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                        shadows: [
                                          Shadow(
                                            color: Colors.black54,
                                            blurRadius: 4,
                                          ),
                                        ],
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 4),
                                    // Star rating
                                    Row(
                                      children: List.generate(5, (i) {
                                        return Icon(
                                          i < (rating as num).round()
                                              ? Icons.star
                                              : Icons.star_border,
                                          color: Colors.white,
                                          size: 16,
                                        );
                                      }),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}
