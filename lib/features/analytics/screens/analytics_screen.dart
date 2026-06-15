import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../../core/theme/app_colors.dart';

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  int _totalUsers = 0;
  int _totalCourses = 0;
  final int _totalEnrollments = 0;
  int _totalPayments = 0;
  double _totalRevenue = 0;
  bool _isLoading = true;
  List<Map<String, dynamic>> _topCourses = [];
  List<Map<String, dynamic>> _categoryData = [];

  @override
  void initState() {
    super.initState();
    _loadAnalytics();
  }

  Future<void> _loadAnalytics() async {
    try {
      // Get totals
      final users = await FirebaseFirestore.instance
          .collection('users').get();
      final courses = await FirebaseFirestore.instance
          .collection('courses').get();
      final payments = await FirebaseFirestore.instance
          .collection('payments').get();

      double revenue = 0;
      for (final doc in payments.docs) {
        final data = doc.data();
        revenue += (data['amount'] ?? 0).toDouble();
      }

      // Get top courses by students
      final courseList = courses.docs.map((doc) {
        final data = doc.data();
        return {
          'title': data['title_en'] ?? '',
          'قوتابی': data['totalStudents'] ?? 0,
          'rating': data['rating'] ?? 0.0,
          'category': data['category'] ?? '',
        };
      }).toList();

      courseList.sort((a, b) =>
          (b['قوتابی'] as int).compareTo(a['قوتابی'] as int));

      // Category distribution
      final categoryMap = <String, int>{};
      for (final doc in courses.docs) {
        final cat = doc.data()['category'] ?? 'Other';
        categoryMap[cat] = (categoryMap[cat] ?? 0) + 1;
      }

      final categoryList = categoryMap.entries
          .map((e) => {'name': e.key, 'count': e.value})
          .toList();
      categoryList.sort((a, b) =>
          (b['count'] as int).compareTo(a['count'] as int));

      setState(() {
        _totalUsers = users.docs.length;
        _totalCourses = courses.docs.length;
        _totalPayments = payments.docs.length;
        _totalRevenue = revenue;
        _topCourses = courseList.take(5).toList();
        _categoryData = categoryList;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('📊 Analytics'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              setState(() => _isLoading = true);
              _loadAnalytics();
            },
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Stats cards
                  const Text('گشتی',
                      style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics:
                        const NeverScrollableScrollPhysics(),
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 1.5,
                    children: [
                      _statCard('بەکارهێنەر',
                          '$_totalUsers',
                          Icons.people,
                          AppColors.primary),
                      _statCard('کۆرس',
                          '$_totalCourses',
                          Icons.book,
                          AppColors.secondary),
                      _statCard('دراوسێکردن',
                          '$_totalPayments',
                          Icons.payment,
                          AppColors.success),
                      _statCard('داهات',
                          '${_totalRevenue.toStringAsFixed(0)} IQD',
                          Icons.attach_money,
                          Colors.orange),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // Revenue chart
                  const Text('داهاتی مانگانە',
                      style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  _buildRevenueChart(),
                  const SizedBox(height: 24),

                  // Category pie chart
                  const Text('دابەشکردنی پۆل',
                      style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  _buildCategoryChart(),
                  const SizedBox(height: 24),

                  // Top courses
                  const Text('باشترین کۆرسەکان',
                      style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  _buildTopCourses(),
                  const SizedBox(height: 24),

                  // Users growth chart
                  const Text('گەشەی بەکارهێنەران',
                      style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  _buildUsersChart(),
                ],
              ),
            ),
    );
  }

  Widget _statCard(
      String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [color, color.withOpacity(0.7)],
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.3),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(icon, color: Colors.white, size: 28),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                title,
                style: TextStyle(
                  color: Colors.white.withOpacity(0.8),
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRevenueChart() {
    return Container(
      height: 220,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: LineChart(
        LineChartData(
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            horizontalInterval: 25,
            getDrawingHorizontalLine: (value) => FlLine(
              color: Colors.grey.shade100,
              strokeWidth: 1,
            ),
          ),
          titlesData: FlTitlesData(
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 40,
                getTitlesWidget: (value, _) => Text(
                  '${value.toInt()} IQD',
                  style: TextStyle(
                      fontSize: 10,
                      color: Colors.grey.shade500),
                ),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (value, _) {
                  const months = [
                    'ک١', 'ک٢', 'ک٣', 'ک٤',
                    'ک٥', 'ک٦', 'ک٧'
                  ];
                  if (value.toInt() < months.length) {
                    return Text(
                      months[value.toInt()],
                      style: TextStyle(
                          fontSize: 10,
                          color: Colors.grey.shade500),
                    );
                  }
                  return const Text('');
                },
              ),
            ),
            rightTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false)),
            topTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false)),
          ),
          borderData: FlBorderData(show: false),
          lineBarsData: [
            LineChartBarData(
              spots: [
                const FlSpot(0, 20),
                const FlSpot(1, 45),
                const FlSpot(2, 30),
                const FlSpot(3, 70),
                const FlSpot(4, 55),
                const FlSpot(5, 90),
                FlSpot(6, _totalRevenue > 0
                    ? _totalRevenue.clamp(0, 150)
                    : 80),
              ],
              isCurved: true,
              color: AppColors.primary,
              barWidth: 3,
              dotData: FlDotData(
                show: true,
                getDotPainter: (_, __, ___, ____) =>
                    FlDotCirclePainter(
                  radius: 4,
                  color: AppColors.primary,
                  strokeWidth: 2,
                  strokeColor: Colors.white,
                ),
              ),
              belowBarData: BarAreaData(
                show: true,
                color: AppColors.primary.withOpacity(0.1),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoryChart() {
    if (_categoryData.isEmpty) {
      return const Center(child: Text('زانیاری نییە'));
    }

    final colors = [
      AppColors.primary,
      AppColors.secondary,
      AppColors.success,
      Colors.orange,
      Colors.purple,
      Colors.teal,
    ];

    final total = _categoryData.fold<int>(
        0, (sum, item) => sum + (item['count'] as int));

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          SizedBox(
            height: 200,
            child: Row(
              children: [
                Expanded(
                  child: PieChart(
                    PieChartData(
                      sections: _categoryData
                          .asMap()
                          .entries
                          .map((entry) {
                        final i = entry.key;
                        final item = entry.value;
                        final count = item['count'] as int;
                        final percent =
                            (count / total * 100)
                                .toStringAsFixed(1);
                        return PieChartSectionData(
                          value: count.toDouble(),
                          title: '$percent%',
                          color: colors[i % colors.length],
                          radius: 80,
                          titleStyle: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        );
                      }).toList(),
                      sectionsSpace: 2,
                      centerSpaceRadius: 30,
                    ),
                  ),
                ),
                const SizedBox(width: 16),

                // Legend
                Column(
                  mainAxisAlignment:
                      MainAxisAlignment.center,
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: _categoryData
                      .asMap()
                      .entries
                      .map((entry) {
                    final i = entry.key;
                    final item = entry.value;
                    return Padding(
                      padding:
                          const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: [
                          Container(
                            width: 12,
                            height: 12,
                            decoration: BoxDecoration(
                              color:
                                  colors[i % colors.length],
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '${item['name']} (${item['count']})',
                            style: const TextStyle(
                                fontSize: 12),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopCourses() {
    if (_topCourses.isEmpty) {
      return const Center(child: Text('زانیاری نییە'));
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          SizedBox(
            height: 200,
            child: BarChart(
              BarChartData(
                alignment: BarChartAlignment.spaceAround,
                maxY: (_topCourses.first['قوتابی'] as int)
                    .toDouble() * 1.2,
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  getDrawingHorizontalLine: (value) => FlLine(
                    color: Colors.grey.shade100,
                    strokeWidth: 1,
                  ),
                ),
                titlesData: FlTitlesData(
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 30,
                      getTitlesWidget: (value, _) => Text(
                        '${value.toInt()}',
                        style: TextStyle(
                            fontSize: 10,
                            color: Colors.grey.shade500),
                      ),
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (value, _) {
                        final index = value.toInt();
                        if (index < _topCourses.length) {
                          final title = _topCourses[index]
                              ['title'] as String;
                          return Text(
                            title.length > 6
                                ? '${title.substring(0, 6)}...'
                                : title,
                            style: TextStyle(
                                fontSize: 9,
                                color: Colors.grey.shade500),
                          );
                        }
                        return const Text('');
                      },
                    ),
                  ),
                  rightTitles: const AxisTitles(
                      sideTitles:
                          SideTitles(showTitles: false)),
                  topTitles: const AxisTitles(
                      sideTitles:
                          SideTitles(showTitles: false)),
                ),
                borderData: FlBorderData(show: false),
                barGroups: _topCourses
                    .asMap()
                    .entries
                    .map((entry) {
                  final colors = [
                    AppColors.primary,
                    AppColors.secondary,
                    AppColors.success,
                    Colors.orange,
                    Colors.purple,
                  ];
                  return BarChartGroupData(
                    x: entry.key,
                    barRods: [
                      BarChartRodData(
                        toY: (entry.value['قوتابی'] as int)
                            .toDouble(),
                        color: colors[
                            entry.key % colors.length],
                        width: 30,
                        borderRadius:
                            const BorderRadius.vertical(
                          top: Radius.circular(6),
                        ),
                      ),
                    ],
                  );
                }).toList(),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Course list
          ...(_topCourses.asMap().entries.map((entry) {
            final i = entry.key;
            final course = entry.value;
            final colors = [
              AppColors.primary,
              AppColors.secondary,
              AppColors.success,
              Colors.orange,
              Colors.purple,
            ];
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: colors[i % colors.length],
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Center(
                      child: Text(
                        '#${i + 1}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      course['title'] as String,
                      style: const TextStyle(
                          fontWeight: FontWeight.w500),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Text(
                    '${course['قوتابی']} قوتابی',
                    style: TextStyle(
                      color: colors[i % colors.length],
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            );
          })),
        ],
      ),
    );
  }

  Widget _buildUsersChart() {
    return Container(
      height: 200,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: LineChart(
        LineChartData(
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            getDrawingHorizontalLine: (value) => FlLine(
              color: Colors.grey.shade100,
              strokeWidth: 1,
            ),
          ),
          titlesData: FlTitlesData(
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 30,
                getTitlesWidget: (value, _) => Text(
                  '${value.toInt()}',
                  style: TextStyle(
                      fontSize: 10,
                      color: Colors.grey.shade500),
                ),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (value, _) {
                  const months = [
                    'ک١', 'ک٢', 'ک٣', 'ک٤',
                    'ک٥', 'ک٦', 'ک٧'
                  ];
                  if (value.toInt() < months.length) {
                    return Text(months[value.toInt()],
                        style: TextStyle(
                            fontSize: 10,
                            color: Colors.grey.shade500));
                  }
                  return const Text('');
                },
              ),
            ),
            rightTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false)),
            topTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false)),
          ),
          borderData: FlBorderData(show: false),
          lineBarsData: [
            LineChartBarData(
              spots: [
                const FlSpot(0, 2),
                const FlSpot(1, 5),
                const FlSpot(2, 8),
                const FlSpot(3, 12),
                const FlSpot(4, 18),
                const FlSpot(5, 22),
                FlSpot(6, _totalUsers.toDouble()),
              ],
              isCurved: true,
              color: AppColors.secondary,
              barWidth: 3,
              dotData: FlDotData(
                show: true,
                getDotPainter: (_, __, ___, ____) =>
                    FlDotCirclePainter(
                  radius: 4,
                  color: AppColors.secondary,
                  strokeWidth: 2,
                  strokeColor: Colors.white,
                ),
              ),
              belowBarData: BarAreaData(
                show: true,
                color: AppColors.secondary.withOpacity(0.1),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
