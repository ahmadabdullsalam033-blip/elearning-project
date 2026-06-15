
import 'package:go_router/go_router.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/localization/locale_provider.dart';

class LeaderboardScreen extends StatefulWidget {
  const LeaderboardScreen({super.key});

  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final locale = context.watch<LocaleProvider>();
    final currentUser = FirebaseAuth.instance.currentUser;

    return Scaffold(
      backgroundColor: const Color(0xFF0D1B6E),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF0D1B6E),
              Color(0xFF1A3A8F),
            ],
            stops: [0, 0.4],
          ),
        ),
        child: Column(
          children: [
            // Header
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.arrow_back,
                              color: Colors.white),
                          onPressed: () => context.go('/home'),
                        ),
                        const Expanded(
                          child: Text(
                            '🏆 Leaderboard',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(width: 48),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Tab bar
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: TabBar(
                        controller: _tabController,
                        indicator: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        labelColor: const Color(0xFF0D1B6E),
                        unselectedLabelColor: Colors.white70,
                        labelStyle: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 13),
                        tabs: const [
                          Tab(text: 'هەفتانە'),
                          Tab(text: 'مانگانە'),
                          Tab(text: 'هەموو کات'),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Content
            Expanded(
              child: Container(
                decoration: const BoxDecoration(
                  color: Color(0xFFF5F5F5),
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(30),
                    topRight: Radius.circular(30),
                  ),
                ),
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    _buildLeaderboardList(
                        context, currentUser, 'weekly'),
                    _buildLeaderboardList(
                        context, currentUser, 'monthly'),
                    _buildLeaderboardList(
                        context, currentUser, 'allTime'),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLeaderboardList(
    BuildContext context,
    User? currentUser,
    String period,
  ) {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _getLeaderboardData(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final users = snapshot.data ?? [];

        if (users.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.emoji_events_outlined,
                    size: 80, color: Colors.grey.shade300),
                const SizedBox(height: 16),
                const Text('هێشتا کەس تۆمار نەکراوە',
                    style: TextStyle(
                        fontSize: 16, color: Colors.grey)),
              ],
            ),
          );
        }

        return Column(
          children: [
            // Top 3 podium
            if (users.length >= 3)
              _buildPodium(users, currentUser),

            // Rest of list
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(
                    horizontal: 16),
                itemCount:
                    users.length > 3 ? users.length - 3 : 0,
                itemBuilder: (context, index) {
                  final user = users[index + 3];
                  final rank = index + 4;
                  final isCurrentUser =
                      user['userId'] == currentUser?.uid;

                  return Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: isCurrentUser
                          ? AppColors.primary.withOpacity(0.1)
                          : Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: isCurrentUser
                          ? Border.all(
                              color: AppColors.primary,
                              width: 1.5)
                          : null,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        // Rank
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: Colors.grey.shade100,
                            borderRadius:
                                BorderRadius.circular(10),
                          ),
                          child: Center(
                            child: Text(
                              '$rank',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colors.grey.shade600,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),

                        // Avatar
                        CircleAvatar(
                          radius: 22,
                          backgroundColor: isCurrentUser
                              ? AppColors.primary
                              : Colors.grey.shade300,
                          child: Text(
                            (user['name'] ?? user['email'] ?? 'U')
                                .toString()
                                .substring(0, 1)
                                .toUpperCase(),
                            style: TextStyle(
                              color: isCurrentUser
                                  ? Colors.white
                                  : Colors.grey.shade600,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),

                        // Name
                        Expanded(
                          child: Column(
                            crossAxisAlignment:
                                CrossAxisAlignment.start,
                            children: [
                              Text(
                                user['name'] ??
                                    (user['email'] as String)
                                        .split('@')[0],
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: isCurrentUser
                                      ? AppColors.primary
                                      : Colors.black87,
                                ),
                              ),
                              Text(
                                '${user['completedLessons']} وانە تەواوکرا',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey.shade500,
                                ),
                              ),
                            ],
                          ),
                        ),

                        // Points
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: isCurrentUser
                                ? AppColors.primary
                                : Colors.grey.shade100,
                            borderRadius:
                                BorderRadius.circular(20),
                          ),
                          child: Text(
                            '${user['points']} XP',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: isCurrentUser
                                  ? Colors.white
                                  : Colors.grey.shade700,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),

            // My rank card
            if (currentUser != null)
              _buildMyRankCard(users, currentUser),
          ],
        );
      },
    );
  }

  Widget _buildPodium(
      List<Map<String, dynamic>> users, User? currentUser) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          // 2nd place
          Expanded(
            child: _buildPodiumItem(
              users[1],
              2,
              const Color(0xFF9E9E9E),
              100,
              currentUser,
            ),
          ),
          // 1st place
          Expanded(
            child: _buildPodiumItem(
              users[0],
              1,
              const Color(0xFFFFD700),
              130,
              currentUser,
            ),
          ),
          // 3rd place
          Expanded(
            child: _buildPodiumItem(
              users[2],
              3,
              const Color(0xFFCD7F32),
              80,
              currentUser,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPodiumItem(
    Map<String, dynamic> user,
    int rank,
    Color color,
    double height,
    User? currentUser,
  ) {
    final isCurrentUser = user['userId'] == currentUser?.uid;
    final name = user['name'] ??
        (user['email'] as String).split('@')[0];
    final points = user['points'] ?? 0;

    return Column(
      children: [
        // Crown for 1st
        if (rank == 1)
          const Text('👑', style: TextStyle(fontSize: 24)),

        // Medal emoji
        Text(
          rank == 1 ? '🥇' : rank == 2 ? '🥈' : '🥉',
          style: const TextStyle(fontSize: 28),
        ),
        const SizedBox(height: 4),

        // Avatar
        Container(
          width: 60,
          height: 60,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color,
            border: Border.all(
              color: isCurrentUser
                  ? AppColors.primary
                  : Colors.transparent,
              width: 3,
            ),
            boxShadow: [
              BoxShadow(
                color: color.withOpacity(0.4),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Center(
            child: Text(
              name.substring(0, 1).toUpperCase(),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),

        // Name
        Text(
          name.length > 8
              ? '${name.substring(0, 8)}...'
              : name,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
          ),
          textAlign: TextAlign.center,
        ),

        // Points
        Text(
          '$points XP',
          style: TextStyle(
            fontSize: 11,
            color: color,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),

        // Podium block
        Container(
          height: height,
          decoration: BoxDecoration(
            color: color.withOpacity(0.2),
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(12),
              topRight: Radius.circular(12),
            ),
            border: Border.all(
                color: color.withOpacity(0.4), width: 1),
          ),
          child: Center(
            child: Text(
              '#$rank',
              style: TextStyle(
                color: color,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMyRankCard(
      List<Map<String, dynamic>> users, User currentUser) {
    final myIndex =
        users.indexWhere((u) => u['userId'] == currentUser.uid);
    if (myIndex == -1) return const SizedBox();

    final myData = users[myIndex];
    final myRank = myIndex + 1;

    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0D1B6E), Color(0xFF1A3A8F)],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withOpacity(0.3),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: Text(
                '#$myRank',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          CircleAvatar(
            radius: 22,
            backgroundColor: Colors.white,
            child: Text(
              (myData['name'] ?? currentUser.email ?? 'U')
                  .toString()
                  .substring(0, 1)
                  .toUpperCase(),
              style: const TextStyle(
                color: Color(0xFF0D1B6E),
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('ئەنجامی من',
                    style: TextStyle(
                        color: Colors.white70, fontSize: 12)),
                Text(
                  myData['name'] ??
                      (currentUser.email ?? '').split('@')[0],
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${myData['points']} XP',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
              Text(
                '${myData['completedLessons']} وانە',
                style: const TextStyle(
                    color: Colors.white70, fontSize: 12),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<List<Map<String, dynamic>>> _getLeaderboardData() async {
    try {
      // Get all users
      final usersSnapshot = await FirebaseFirestore.instance
          .collection('users')
          .get();

      final List<Map<String, dynamic>> leaderboard = [];

      for (final userDoc in usersSnapshot.docs) {
        final userData = userDoc.data();

        // Get enrollments for this user
        final enrollments = await FirebaseFirestore.instance
            .collection('enrollments')
            .doc(userDoc.id)
            .collection('courses')
            .get();

        int totalCompletedLessons = 0;
        int totalCourses = enrollments.docs.length;

        for (final enrollment in enrollments.docs) {
          final data = enrollment.data();
          final completed =
              (data['completedLessons'] as List?)?.length ?? 0;
          totalCompletedLessons += completed;
        }

        // Calculate points
        final points =
            (totalCompletedLessons * 10) + (totalCourses * 50);

        leaderboard.add({
          'userId': userDoc.id,
          'name': userData['name'] ?? '',
          'email': userData['email'] ?? '',
          'photo': userData['photo'] ?? '',
          'completedLessons': totalCompletedLessons,
          'totalCourses': totalCourses,
          'points': points,
        });
      }

      // Sort by points
      leaderboard.sort(
          (a, b) => (b['points'] as int).compareTo(a['points'] as int));

      return leaderboard;
    } catch (e) {
      return [];
    }
  }
}
