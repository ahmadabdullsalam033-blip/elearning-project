import '../../../core/utils/number_utils.dart';
import '../../../core/utils/number_utils.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../core/theme/app_colors.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  static const Map<String, Map<String, String>> _catDict = {
    'پڕۆگرامسازی': {'en': 'Programming', 'ar': 'البرمجة'},
    'دیزاین': {'en': 'Design', 'ar': 'التصميم'},
    'بازرگانی': {'en': 'Business', 'ar': 'الأعمال'},
    'زمان': {'en': 'Language', 'ar': 'اللغة'},
    'زانست': {'en': 'Science', 'ar': 'العلوم'},
    'بیرکاری': {'en': 'Math', 'ar': 'الرياضيات'},
    'هونەر': {'en': 'Art', 'ar': 'الفن'},
    'موزیک': {'en': 'Music', 'ar': 'الموسيقى'},
    'تەندروستی': {'en': 'Health', 'ar': 'الصحة'},
    'وێنەکێشان': {'en': 'Drawing', 'ar': 'الرسم'},
  };
  final Map<String, Map<String, String>> _catTranslations = {};

  String _translateCategory(String cat, locale) {
    if (cat.startsWith('class_')) {
      final parts = cat.replaceFirst('class_', '').split('_');
      final num = parts[0];
      final branch = parts.length > 1 ? parts[1] : '';
      final branchKu = {'science': 'زانستی', 'literary': 'ئەدەبی', 'vocational': 'پیشەیی'};
      final branchAr = {'science': 'علمي', 'literary': 'أدبي', 'vocational': 'مهني'};
      final branchEn = {'science': 'Science', 'literary': 'Literary', 'vocational': 'Vocational'};
      final branchText = branch.isNotEmpty ? ' ' : '';
      if (locale.isKurdish) return 'پۆلی ' + num + (branch.isNotEmpty ? ' ' + (branchKu[branch] ?? branch) : '');
      if (locale.isArabic) return 'الصف ' + num + (branch.isNotEmpty ? ' ' + (branchAr[branch] ?? branch) : '');
      return 'Class ' + num + (branch.isNotEmpty ? ' ' + (branchEn[branch] ?? branch) : '');
    }
    if (locale.isKurdish) return cat;
    final lang = locale.isArabic ? 'ar' : 'en';
    if (_catTranslations[cat] != null) return _catTranslations[cat]![lang] ?? cat;
    return _catDict[cat]?[lang] ?? cat;
  }

  final _searchController = TextEditingController();
  String _searchQuery = '';
  String _selectedCategory = 'هەموو';
  List<String> _categories = ['هەموو'];

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('courses')
          .get();
      final cats = <String>{'هەموو'};
      for (final doc in snapshot.docs) {
        final data = doc.data();
        final cat = data['category'] ?? '';
        if (cat.toString().isNotEmpty) {
          cats.add(cat.toString());
          // Store custom translations
          if (data['category_en'] != null && data['category_en'].toString().isNotEmpty) {
            _catTranslations[cat.toString()] = {
              'en': data['category_en'].toString(),
              'ar': data['category_ar']?.toString() ?? cat.toString(),
            };
          }
        }
      }
      if (mounted) setState(() => _categories = cats.toList());
    } catch (_) {}
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final locale = context.watch<LocaleProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Text(locale.tr('search')),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/home'),
        ),
      ),
      body: Column(
        children: [
          // Search bar
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _searchController,
              autofocus: true,
              decoration: InputDecoration(
                hintText: locale.tr('search'),
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _searchQuery = '');
                        },
                      )
                    : null,
              ),
              onChanged: (v) => setState(() => _searchQuery = v.toLowerCase()),
            ),
          ),

          // Category filter
          SizedBox(
            height: 45,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _categories.length,
              itemBuilder: (context, index) {
                final cat = _categories[index];
                final locale = context.watch<LocaleProvider>();
                final displayCat = index == 0
                    ? locale.tr('all')
                    : _translateCategory(cat, locale);
                final isSelected = _selectedCategory == cat;
                return GestureDetector(
                  onTap: () => setState(() => _selectedCategory = cat),
                  child: Container(
                    margin: const EdgeInsets.only(right: 8),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppColors.primary
                          : AppColors.primary.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      displayCat,
                      style: TextStyle(
                        color: isSelected ? Colors.white : AppColors.primary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 16),

          // Results
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('courses')
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return Center(child: Text(locale.tr('no_results')));
                }

                final docs = snapshot.data!.docs.where((doc) {
                  final data = doc.data() as Map<String, dynamic>;
                  final titleEn = (data['title_en'] ?? '').toLowerCase();
                  final titleAr = (data['title_ar'] ?? '').toLowerCase();
                  final category = data['category'] ?? '';

                  final matchesSearch = _searchQuery.isEmpty ||
                      titleEn.contains(_searchQuery) ||
                      titleAr.contains(_searchQuery);

                  final matchesCategory = _selectedCategory == 'هەموو' ||
                      category == _selectedCategory ||
                      category.contains(_selectedCategory) ||
                      _selectedCategory.contains(category);

                  return matchesSearch && matchesCategory;
                }).toList();

                if (docs.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.search_off,
                            size: 64, color: Colors.grey.shade400),
                        const SizedBox(height: 16),
                        Text(locale.tr('no_results')),
                        const SizedBox(height: 8),
                        Text('Try a different search term',
                            style: TextStyle(color: Colors.grey.shade600)),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    final doc = docs[index];
                    final data = doc.data() as Map<String, dynamic>;
                    final title = locale.isKurdish ? (data['title_ku'] ?? data['title_en'] ?? '') : locale.isArabic ? (data['title_ar'] ?? data['title_en'] ?? '') : (data['title_en'] ?? data['title_ku'] ?? '');
                    final price = data['price'] ?? 0;
                    final rating = data['rating'] ?? 0.0;
                    final students = data['totalStudents'] ?? 0;
                    final category = data['category'] ?? '';
                    final courseTitle = locale.isKurdish ? (data['title_ku'] ?? data['title_en'] ?? '') :
                                        locale.isArabic ? (data['title_ar'] ?? data['title_en'] ?? '') :
                                        (data['title_en'] ?? data['title_ku'] ?? '');

                    return GestureDetector(
                      onTap: () => context.go('/course/${doc.id}'),
                      child: Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        child: Row(
                          children: [
                            Container(
                              width: 90,
                              height: 90,
                              decoration: const BoxDecoration(
                                color: AppColors.primary,
                                borderRadius: BorderRadius.only(
                                  topLeft: Radius.circular(12),
                                  bottomLeft: Radius.circular(12),
                                ),
                              ),
                              child: const Icon(Icons.play_circle,
                                  color: Colors.white, size: 36),
                            ),
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      title,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 15),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 4),
                                    Text(_translateCategory(category, locale),
                                        style: TextStyle(
                                            color: Colors.grey.shade600,
                                            fontSize: 12)),
                                    const SizedBox(height: 6),
                                    Row(
                                      children: [
                                        const Icon(Icons.star,
                                            color: Colors.amber, size: 14),
                                        Text(' $rating',
                                            style: const TextStyle(
                                                fontSize: 12)),
                                        const SizedBox(width: 8),
                                        Text('$students ${locale.tr("students")}',
                                            style: TextStyle(
                                                color: Colors.grey.shade600,
                                                fontSize: 12)),
                                        const Spacer(),
                                        Text(
                                          price == 0
                                              ? locale.tr('free')
                                              : locale.isKurdish ? '${toArabicNumerals((price as num).toInt())} دیناری عێراقی' : locale.isArabic ? '${toArabicNumerals((price as num).toInt())} دینار العراقي' : '${(price as num).toInt()} IQD',
                                          style: const TextStyle(
                                            color: AppColors.primary,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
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
    );
  }
}
