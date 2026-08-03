import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class ScheduleScreen extends StatefulWidget {
  const ScheduleScreen({super.key});

  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen> {
  // Tab chủ đạo: 0 = Sắp tới, 1 = Đã đấu
  int _activeTab = 0;
  final Set<String> _expandedMatchIds = {};

  static const Color beerColor = Color(0xFFFFC107); // Vàng Bia đẳng cấp

  bool get isDark => Theme.of(context).brightness == Brightness.dark;
  Color get primaryBg => isDark ? const Color(0xFF121212) : const Color(0xFFF5F5F5);
  Color get secondaryBg => isDark ? const Color(0xFF1E1E1E) : Colors.white;
  Color get textColor => isDark ? Colors.white : Colors.black;
  Color get subtitleColor => isDark ? Colors.white70 : const Color(0xFF454545);
  Color get borderColor => isDark ? const Color(0xFF303030) : const Color(0xFFE0E0E0);

  // (Hardcoded match arrays removed)

  bool _isAdmin = false;

  @override
  void initState() {
    super.initState();
    _checkRole();
  }

  Future<void> _checkRole() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        final doc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
        if (doc.exists && doc.data() != null && mounted) {
          setState(() {
            _isAdmin = doc.get('role') == 'admin';
          });
        }
      }
    } catch (e) {
      print("Check role error: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: primaryBg,
      appBar: AppBar(
        backgroundColor: secondaryBg,
        title: Text(
          'Lịch Thi Đấu',
          style: TextStyle(
            color: textColor,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        automaticallyImplyLeading: false,
        elevation: 0,
      ),
      body: Column(
        children: [
          // 2 TAB PHÂN LOẠI LỊCH ĐẤU
          Padding(
            padding: const EdgeInsets.only(left: 16.0, right: 16.0, top: 16.0, bottom: 8.0),
            child: Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      setState(() {
                        _activeTab = 0;
                      });
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        color: _activeTab == 0 ? beerColor : secondaryBg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: _activeTab == 0 ? beerColor : borderColor,
                          width: 1,
                        ),
                      ),
                      child: Text(
                        'Sắp diễn ra',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: _activeTab == 0 ? Colors.black : subtitleColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      setState(() {
                        _activeTab = 1;
                      });
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        color: _activeTab == 1 ? beerColor : secondaryBg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: _activeTab == 1 ? beerColor : borderColor,
                          width: 1,
                        ),
                      ),
                      child: Text(
                        'Đã kết thúc',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: _activeTab == 1 ? Colors.black : subtitleColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          if (_isAdmin) ...[
            Padding(
              padding: const EdgeInsets.only(left: 16.0, right: 16.0, bottom: 8.0),
              child: _buildAdminControls(),
            ),
          ],

          // DANH SÁCH CHI TIẾT
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('users').snapshots(),
              builder: (context, usersSnapshot) {
                if (usersSnapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator(color: beerColor));
                }
                if (usersSnapshot.hasError) {
                  return Center(
                    child: Text(
                      'Lỗi tải danh sách thành viên',
                      style: TextStyle(color: subtitleColor, fontSize: 14),
                    ),
                  );
                }

                final List<Map<String, dynamic>> allUsers = [];
                if (usersSnapshot.hasData && usersSnapshot.data != null) {
                  for (var doc in usersSnapshot.data!.docs) {
                    final data = doc.data() as Map<String, dynamic>;
                    allUsers.add({
                      'uid': doc.id,
                      'name': data['name'] ?? 'Ẩn danh',
                      'jerseyNumber': data['jerseyNumber'] ?? '',
                      'role': data['role'] ?? 'user',
                    });
                  }
                }

                return StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance.collection('matches').snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator(color: beerColor));
                    }
                    if (snapshot.hasError) {
                      return Center(
                        child: Text(
                          'Lỗi tải lịch thi đấu',
                          style: TextStyle(color: subtitleColor, fontSize: 14),
                        ),
                      );
                    }

                    List<Map<String, dynamic>> upcoming = [];
                    List<Map<String, dynamic>> past = [];

                    if (snapshot.hasData && snapshot.data != null) {
                      for (var doc in snapshot.data!.docs) {
                        final data = doc.data() as Map<String, dynamic>;
                        final String docId = doc.id;
                        final String opponent = data['opponent'] ?? '';
                        final String date = data['date'] ?? '';
                        final String time = data['time'] ?? '';
                        final String field = data['field'] ?? '';
                        final String type = data['type'] ?? '';
                        final String status = data['status'] ?? 'upcoming';
                        final int homeScore = data['homeScore'] ?? 0;
                        final int awayScore = data['awayScore'] ?? 0;
                        final List<dynamic> registeredPlayers = data['registeredPlayers'] ?? [];
                        final List<dynamic> busyPlayers = data['busyPlayers'] ?? [];
                        
                        final Map<String, dynamic> matchMap = {
                          'id': docId,
                          'opponent': opponent,
                          'date': date,
                          'time': time,
                          'field': field,
                          'type': type,
                          'status': status,
                          'homeScore': homeScore,
                          'awayScore': awayScore,
                          'registeredPlayers': registeredPlayers,
                          'registeredCount': registeredPlayers.length,
                          'busyPlayers': busyPlayers,
                          'busyCount': busyPlayers.length,
                        };

                        if (status == 'upcoming') {
                          upcoming.add(matchMap);
                        } else {
                          past.add(matchMap);
                        }
                      }
                      
                      upcoming.sort((a, b) => (a['date'] as String).compareTo(b['date'] as String));
                      past.sort((a, b) => (b['date'] as String).compareTo(a['date'] as String));
                    }

                    if (_activeTab == 0) {
                      return _buildUpcomingList(upcoming, allUsers);
                    } else {
                      return _buildPastList(past, allUsers);
                    }
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // DANH SÁCH TRẬN SẮP DIỄN RA
  Widget _buildUpcomingList(List<Map<String, dynamic>> matches, List<Map<String, dynamic>> allUsers) {
    if (matches.isEmpty) {
      return Center(
        child: Text(
          'Không có lịch thi đấu sắp tới',
          style: TextStyle(color: subtitleColor, fontSize: 14),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      physics: const BouncingScrollPhysics(),
      itemCount: matches.length,
      separatorBuilder: (context, index) => const SizedBox(height: 16),
      itemBuilder: (context, index) {
        final match = matches[index];
        final dynamic id = match['id'];
        final String currentUid = FirebaseAuth.instance.currentUser?.uid ?? '';
        final List<dynamic> registeredPlayers = match['registeredPlayers'] ?? [];
        final List<dynamic> busyPlayers = match['busyPlayers'] ?? [];

        final bool isRegistered = registeredPlayers.contains(currentUid);
        final bool isBusy = busyPlayers.contains(currentUid);

        final registeredUsers = allUsers.where((u) => registeredPlayers.contains(u['uid'])).toList();
        final busyUsers = allUsers.where((u) => busyPlayers.contains(u['uid'])).toList();
        final notVotedUsers = allUsers.where((u) => !registeredPlayers.contains(u['uid']) && !busyPlayers.contains(u['uid'])).toList();

        return Container(
          decoration: BoxDecoration(
            color: secondaryBg,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: borderColor, width: 1),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Thông tin chính trận đấu
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Row(
                  children: [
                    // Badge thời gian
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: beerColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: beerColor, width: 0.5),
                      ),
                      child: Column(
                        children: [
                          Text(
                            match['time'],
                            style: const TextStyle(
                              color: beerColor,
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            match['date'].length >= 5 ? match['date'].substring(0, 5) : match['date'], // Lấy dd/MM
                            style: TextStyle(
                              color: textColor,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    // Tên đội đối thủ & thông tin sân
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            match['type'].toUpperCase(),
                            style: const TextStyle(
                              color: beerColor,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1.0,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'FC Beer  VS  ${match['opponent']}',
                            style: TextStyle(
                              color: textColor,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              const Icon(Icons.place, color: Colors.grey, size: 14),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  match['field'],
                                  style: const TextStyle(
                                    color: Colors.grey,
                                    fontSize: 12,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    if (_isAdmin) ...[
                      const SizedBox(width: 8),
                      IconButton(
                        icon: const Icon(Icons.edit, color: beerColor, size: 20),
                        onPressed: () => _showEditMatchBottomSheet(match),
                        constraints: const BoxConstraints(),
                        padding: const EdgeInsets.all(8),
                      ),
                      IconButton(
                        icon: const Icon(Icons.check, color: Color(0xFF4CD964), size: 20),
                        onPressed: () => _showFinishMatchDialog(match),
                        constraints: const BoxConstraints(),
                        padding: const EdgeInsets.all(8),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete, color: Colors.redAccent, size: 20),
                        onPressed: () => _confirmDeleteMatch(match),
                        constraints: const BoxConstraints(),
                        padding: const EdgeInsets.all(8),
                      ),
                    ],
                  ],
                ),
              ),

              // Divider
              Divider(color: borderColor, height: 1),

              // Dưới: Trạng thái điểm danh thành viên & Bình chọn
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Hàng chứa 2 nút: Tham gia và Bận
                    Row(
                      children: [
                        // Nút THAM GIA
                        Expanded(
                          child: GestureDetector(
                            onTap: () {
                              if (currentUid.isEmpty) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Vui lòng đăng nhập để bình chọn!')),
                                );
                                return;
                              }
                              final DocumentReference docRef = FirebaseFirestore.instance.collection('matches').doc(id.toString());
                              if (isRegistered) {
                                docRef.update({
                                  'registeredPlayers': FieldValue.arrayRemove([currentUid])
                                }).catchError((e) {
                                  print("Lỗi hủy đăng ký: $e");
                                });
                              } else {
                                docRef.update({
                                  'registeredPlayers': FieldValue.arrayUnion([currentUid]),
                                  'busyPlayers': FieldValue.arrayRemove([currentUid])
                                }).catchError((e) {
                                  print("Lỗi đăng ký: $e");
                                });
                              }
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              decoration: BoxDecoration(
                                color: isRegistered ? const Color(0xFF4CD964) : Colors.transparent,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: const Color(0xFF4CD964),
                                  width: 1.5,
                                ),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    isRegistered ? Icons.check_circle : Icons.check_circle_outline,
                                    color: isRegistered ? Colors.black : const Color(0xFF4CD964),
                                    size: 16,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    'Tham gia',
                                    style: TextStyle(
                                      color: isRegistered ? Colors.black : const Color(0xFF4CD964),
                                      fontSize: 13,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        // Nút BẬN
                        Expanded(
                          child: GestureDetector(
                            onTap: () {
                              if (currentUid.isEmpty) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Vui lòng đăng nhập để bình chọn!')),
                                );
                                return;
                              }
                              final DocumentReference docRef = FirebaseFirestore.instance.collection('matches').doc(id.toString());
                              if (isBusy) {
                                docRef.update({
                                  'busyPlayers': FieldValue.arrayRemove([currentUid])
                                }).catchError((e) {
                                  print("Lỗi hủy bận: $e");
                                });
                              } else {
                                docRef.update({
                                  'busyPlayers': FieldValue.arrayUnion([currentUid]),
                                  'registeredPlayers': FieldValue.arrayRemove([currentUid])
                                }).catchError((e) {
                                  print("Lỗi báo bận: $e");
                                });
                              }
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              decoration: BoxDecoration(
                                color: isBusy ? const Color(0xFFFF3B30) : Colors.transparent,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: const Color(0xFFFF3B30),
                                  width: 1.5,
                                ),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    isBusy ? Icons.cancel : Icons.cancel_outlined,
                                    color: isBusy ? Colors.white : const Color(0xFFFF3B30),
                                    size: 16,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    'Bận',
                                    style: TextStyle(
                                      color: isBusy ? Colors.white : const Color(0xFFFF3B30),
                                      fontSize: 13,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    // Hàng Thống kê (nhấp vào để mở rộng/thu gọn danh sách chi tiết)
                    InkWell(
                      onTap: () {
                        setState(() {
                          if (_expandedMatchIds.contains(id)) {
                            _expandedMatchIds.remove(id);
                          } else {
                            _expandedMatchIds.add(id);
                          }
                        });
                      },
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                        child: Row(
                          children: [
                            Icon(
                              Icons.analytics_outlined,
                              color: subtitleColor,
                              size: 16,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                '🟢 ${registeredUsers.length} Đi | 🔴 ${busyUsers.length} Bận | ⚪ ${notVotedUsers.length} Chưa bình chọn',
                                style: TextStyle(
                                  color: subtitleColor,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            Icon(
                              _expandedMatchIds.contains(id)
                                  ? Icons.keyboard_arrow_up
                                  : Icons.keyboard_arrow_down,
                              color: subtitleColor,
                              size: 18,
                            ),
                          ],
                        ),
                      ),
                    ),
                    
                    // Danh sách chi tiết khi mở rộng
                    if (_expandedMatchIds.contains(id)) ...[
                      const SizedBox(height: 12),
                      Divider(color: borderColor, height: 1),
                      const SizedBox(height: 12),
                      _buildPlayerGroup('Tham gia (${registeredUsers.length})', registeredUsers, const Color(0xFF4CD964)),
                      const SizedBox(height: 12),
                      _buildPlayerGroup('Bận (${busyUsers.length})', busyUsers, const Color(0xFFFF3B30)),
                      const SizedBox(height: 12),
                      _buildPlayerGroup('Chưa bình chọn (${notVotedUsers.length})', notVotedUsers, Colors.grey),
                    ],
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPlayerGroup(String title, List<Map<String, dynamic>> users, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              title,
              style: TextStyle(
                color: textColor,
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        if (users.isEmpty)
          Padding(
            padding: const EdgeInsets.only(left: 16.0),
            child: Text(
              'Trống',
              style: TextStyle(
                color: subtitleColor.withValues(alpha: 0.6),
                fontSize: 12,
                fontStyle: FontStyle.italic,
              ),
            ),
          )
        else
          Padding(
            padding: const EdgeInsets.only(left: 16.0),
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: users.map((user) {
                final jersey = user['jerseyNumber'].toString();
                final displayName = jersey.isNotEmpty ? "${user['name']} (#$jersey)" : user['name'];
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: color.withValues(alpha: 0.3), width: 0.5),
                  ),
                  child: Text(
                    displayName,
                    style: TextStyle(
                      color: textColor,
                      fontSize: 12,
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
      ],
    );
  }

  // DANH SÁCH TRẬN ĐÃ KẾT THÚC
  Widget _buildPastList(List<Map<String, dynamic>> matches, List<Map<String, dynamic>> allUsers) {
    if (matches.isEmpty) {
      return Center(
        child: Text(
          'Không có trận đấu nào đã kết thúc',
          style: TextStyle(color: subtitleColor, fontSize: 14),
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      physics: const BouncingScrollPhysics(),
      itemCount: matches.length,
      separatorBuilder: (context, index) => const SizedBox(height: 16),
      itemBuilder: (context, index) {
        final match = matches[index];
        final int homeScore = match['homeScore'] ?? 0;
        final int awayScore = match['awayScore'] ?? 0;
        final bool isDraw = homeScore == awayScore;
        final bool isWin = homeScore > awayScore;

        const String homeTeam = 'FC Beer';
        final String awayTeam = match['opponent'] ?? 'Đối thủ';

        Color statusColor = Colors.grey;
        String statusText = 'Hòa';
        if (!isDraw) {
          if (isWin) {
            statusColor = const Color(0xFF4CD964); // Thắng -> Xanh lá
            statusText = 'Thắng';
          } else {
            statusColor = const Color(0xFFFF3B30); // Thua -> Đỏ
            statusText = 'Thua';
          }
        }

        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: secondaryBg,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: borderColor, width: 1),
          ),
          child: Column(
            children: [
              // Thông tin ngày đấu & sân bóng
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Text(
                        match['date'],
                        style: const TextStyle(color: Colors.grey, fontSize: 11),
                      ),
                      const SizedBox(width: 12),
                      const Icon(Icons.place, color: Colors.grey, size: 12),
                      const SizedBox(width: 4),
                      Text(
                        match['field'],
                        style: const TextStyle(color: Colors.grey, fontSize: 11),
                      ),
                    ],
                  ),
                  if (_isAdmin)
                    Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.edit, color: beerColor, size: 18),
                          onPressed: () => _showEditMatchBottomSheet(match),
                          constraints: const BoxConstraints(),
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete, color: Colors.redAccent, size: 18),
                          onPressed: () => _confirmDeleteMatch(match),
                          constraints: const BoxConstraints(),
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                        ),
                      ],
                    ),
                ],
              ),
              const SizedBox(height: 16),

              // Kết quả đối đầu
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Tên đội nhà
                  Expanded(
                    child: Text(
                      homeTeam,
                      textAlign: TextAlign.end,
                      style: TextStyle(
                        color: textColor,
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),

                  // Tỷ số
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 16),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: isDraw
                          ? (isDark ? Colors.grey[800] : Colors.grey[300])
                          : (isWin
                              ? const Color(0xFF4CD964).withValues(alpha: 0.15)
                              : const Color(0xFFFF3B30).withValues(alpha: 0.15)),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '$homeScore - $awayScore',
                      style: TextStyle(
                        color: isDraw
                            ? textColor
                            : (isWin ? const Color(0xFF4CD964) : const Color(0xFFFF3B30)),
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),

                  // Tên đội khách
                  Expanded(
                    child: Text(
                      awayTeam,
                      textAlign: TextAlign.start,
                      style: TextStyle(
                        color: textColor,
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Badge trạng thái kết quả
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: statusColor, width: 0.5),
                ),
                child: Text(
                  statusText,
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildAdminControls() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: secondaryBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Bảng Quản Trị Trận Đấu (Admin Only)',
            style: TextStyle(
              color: textColor,
              fontSize: 15,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _showAddMatchBottomSheet,
              icon: const Icon(Icons.add, size: 18),
              label: const Text('THÊM TRẬN ĐẤU MỚI', style: TextStyle(fontWeight: FontWeight.bold)),
              style: ElevatedButton.styleFrom(
                backgroundColor: beerColor,
                foregroundColor: Colors.black,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.info_outline, color: beerColor, size: 14),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Nhấn vào biểu tượng sửa (bút chì) hoặc xóa (thùng rác) trực tiếp trên mỗi thẻ trận đấu bên dưới để cập nhật lịch hoặc kết quả thi đấu.',
                  style: TextStyle(color: subtitleColor, fontSize: 11, fontStyle: FontStyle.italic),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showAddMatchBottomSheet() {
    final opponentController = TextEditingController();
    final fieldController = TextEditingController();
    final typeController = TextEditingController();
    final homeScoreController = TextEditingController(text: '0');
    final awayScoreController = TextEditingController(text: '0');
    
    DateTime selectedDate = DateTime.now();
    TimeOfDay selectedTime = TimeOfDay.now();
    String status = 'upcoming'; // 'upcoming' hoặc 'past'
    final messenger = ScaffoldMessenger.of(context);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: secondaryBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalState) {
            final String dateStr = "${selectedDate.day.toString().padLeft(2, '0')}/${selectedDate.month.toString().padLeft(2, '0')}/${selectedDate.year}";
            final String timeStr = "${selectedTime.hour.toString().padLeft(2, '0')}:${selectedTime.minute.toString().padLeft(2, '0')}";

            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
                left: 20,
                right: 20,
                top: 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Thêm Trận Đấu Mới',
                      style: TextStyle(
                        color: textColor,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: opponentController,
                      decoration: InputDecoration(
                        labelText: 'Đối thủ (Ví dụ: FC Vodka)',
                        labelStyle: TextStyle(color: subtitleColor),
                        focusedBorder: const UnderlineInputBorder(borderSide: BorderSide(color: beerColor)),
                      ),
                      style: TextStyle(color: textColor),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: fieldController,
                      decoration: InputDecoration(
                        labelText: 'Sân bóng (Ví dụ: Sân Nguyễn Dương)',
                        labelStyle: TextStyle(color: subtitleColor),
                        focusedBorder: const UnderlineInputBorder(borderSide: BorderSide(color: beerColor)),
                      ),
                      style: TextStyle(color: textColor),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: typeController,
                      decoration: InputDecoration(
                        labelText: 'Thể loại (Ví dụ: Giao hữu, Lượt về, Giải Tứ Hùng)',
                        labelStyle: TextStyle(color: subtitleColor),
                        focusedBorder: const UnderlineInputBorder(borderSide: BorderSide(color: beerColor)),
                      ),
                      style: TextStyle(color: textColor),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Ngày đấu: $dateStr', style: TextStyle(color: textColor, fontSize: 14)),
                              TextButton(
                                onPressed: () async {
                                  final DateTime? picked = await showDatePicker(
                                    context: context,
                                    initialDate: selectedDate,
                                    firstDate: DateTime(2025),
                                    lastDate: DateTime(2030),
                                    builder: (context, child) {
                                      return Theme(
                                        data: Theme.of(context).copyWith(
                                          colorScheme: const ColorScheme.dark(
                                            primary: beerColor,
                                            onPrimary: Colors.black,
                                            surface: Color(0xFF1E1E1E),
                                            onSurface: Colors.white,
                                          ),
                                        ),
                                        child: child!,
                                      );
                                    },
                                  );
                                  if (picked != null) {
                                    setModalState(() {
                                      selectedDate = picked;
                                    });
                                  }
                                },
                                child: const Text('Chọn ngày', style: TextStyle(color: beerColor)),
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Giờ đấu: $timeStr', style: TextStyle(color: textColor, fontSize: 14)),
                              TextButton(
                                onPressed: () async {
                                  final TimeOfDay? picked = await showTimePicker(
                                    context: context,
                                    initialTime: selectedTime,
                                    builder: (context, child) {
                                      return Theme(
                                        data: Theme.of(context).copyWith(
                                          colorScheme: const ColorScheme.dark(
                                            primary: beerColor,
                                            onPrimary: Colors.black,
                                            surface: Color(0xFF1E1E1E),
                                            onSurface: Colors.white,
                                          ),
                                        ),
                                        child: child!,
                                      );
                                    },
                                  );
                                  if (picked != null) {
                                    setModalState(() {
                                      selectedTime = picked;
                                    });
                                  }
                                },
                                child: const Text('Chọn giờ', style: TextStyle(color: beerColor)),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text('Trạng thái trận đấu:', style: TextStyle(color: subtitleColor, fontSize: 13)),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        ChoiceChip(
                          label: const Text('Sắp diễn ra'),
                          selected: status == 'upcoming',
                          onSelected: (val) {
                            if (val) setModalState(() => status = 'upcoming');
                          },
                        ),
                        const SizedBox(width: 12),
                        ChoiceChip(
                          label: const Text('Đã kết thúc'),
                          selected: status == 'past',
                          onSelected: (val) {
                            if (val) setModalState(() => status = 'past');
                          },
                        ),
                      ],
                    ),
                    if (status == 'past') ...[
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: homeScoreController,
                              decoration: InputDecoration(
                                labelText: 'Bàn thắng FC Beer',
                                labelStyle: TextStyle(color: subtitleColor),
                                focusedBorder: const UnderlineInputBorder(borderSide: BorderSide(color: beerColor)),
                              ),
                              keyboardType: TextInputType.number,
                              style: TextStyle(color: textColor),
                            ),
                          ),
                          const SizedBox(width: 20),
                          Expanded(
                            child: TextField(
                              controller: awayScoreController,
                              decoration: InputDecoration(
                                labelText: 'Bàn thắng Đối thủ',
                                labelStyle: TextStyle(color: subtitleColor),
                                focusedBorder: const UnderlineInputBorder(borderSide: BorderSide(color: beerColor)),
                              ),
                              keyboardType: TextInputType.number,
                              style: TextStyle(color: textColor),
                            ),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        onPressed: () {
                          final opponent = opponentController.text.trim();
                          final field = fieldController.text.trim();
                          final type = typeController.text.trim();
                          final homeScore = int.tryParse(homeScoreController.text.trim()) ?? 0;
                          final awayScore = int.tryParse(awayScoreController.text.trim()) ?? 0;

                          if (opponent.isEmpty || field.isEmpty || type.isEmpty) {
                            messenger.showSnackBar(
                              const SnackBar(content: Text('Vui lòng nhập đầy đủ thông tin!')),
                            );
                            return;
                          }

                          Navigator.pop(context);

                          FirebaseFirestore.instance.collection('matches').add({
                            'opponent': opponent,
                            'date': dateStr,
                            'time': timeStr,
                            'field': field,
                            'type': type,
                            'status': status,
                            'homeScore': status == 'past' ? homeScore : 0,
                            'awayScore': status == 'past' ? awayScore : 0,
                            'registeredPlayers': [],
                            'busyPlayers': [],
                            'createdAt': FieldValue.serverTimestamp(),
                          }).then((_) {
                            messenger.showSnackBar(
                              const SnackBar(
                                content: Text('Thêm trận đấu thành công!'),
                                backgroundColor: Colors.green,
                              ),
                            );
                          }).catchError((e) {
                            print("Lỗi thêm trận đấu: $e");
                            messenger.showSnackBar(
                              SnackBar(
                                content: Text('Không thể thêm trận đấu: $e'),
                                backgroundColor: Colors.redAccent,
                              ),
                            );
                          });
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: beerColor,
                          foregroundColor: Colors.black,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        child: const Text('THÊM TRẬN ĐẤU', style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showEditMatchBottomSheet(Map<String, dynamic> match) {
    final opponentController = TextEditingController(text: match['opponent']);
    final fieldController = TextEditingController(text: match['field']);
    final typeController = TextEditingController(text: match['type']);
    final homeScoreController = TextEditingController(text: (match['homeScore'] ?? 0).toString());
    final awayScoreController = TextEditingController(text: (match['awayScore'] ?? 0).toString());
    final String? matchId = match['id'];
    
    DateTime initialDate = DateTime.now();
    try {
      final dateParts = (match['date'] as String).split('/');
      if (dateParts.length == 3) {
        initialDate = DateTime(int.parse(dateParts[2]), int.parse(dateParts[1]), int.parse(dateParts[0]));
      }
    } catch (_) {}

    TimeOfDay initialTime = TimeOfDay.now();
    try {
      final timeParts = (match['time'] as String).split(':');
      if (timeParts.length == 2) {
        initialTime = TimeOfDay(hour: int.parse(timeParts[0]), minute: int.parse(timeParts[1]));
      }
    } catch (_) {}

    DateTime selectedDate = initialDate;
    TimeOfDay selectedTime = initialTime;
    String status = match['status'] ?? 'upcoming';
    final messenger = ScaffoldMessenger.of(context);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: secondaryBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalState) {
            final String dateStr = "${selectedDate.day.toString().padLeft(2, '0')}/${selectedDate.month.toString().padLeft(2, '0')}/${selectedDate.year}";
            final String timeStr = "${selectedTime.hour.toString().padLeft(2, '0')}:${selectedTime.minute.toString().padLeft(2, '0')}";

            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
                left: 20,
                right: 20,
                top: 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Chỉnh Sửa Trận Đấu',
                      style: TextStyle(
                        color: textColor,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: opponentController,
                      decoration: InputDecoration(
                        labelText: 'Đối thủ (Ví dụ: FC Vodka)',
                        labelStyle: TextStyle(color: subtitleColor),
                        focusedBorder: const UnderlineInputBorder(borderSide: BorderSide(color: beerColor)),
                      ),
                      style: TextStyle(color: textColor),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: fieldController,
                      decoration: InputDecoration(
                        labelText: 'Sân bóng (Ví dụ: Sân Nguyễn Dương)',
                        labelStyle: TextStyle(color: subtitleColor),
                        focusedBorder: const UnderlineInputBorder(borderSide: BorderSide(color: beerColor)),
                      ),
                      style: TextStyle(color: textColor),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: typeController,
                      decoration: InputDecoration(
                        labelText: 'Thể loại (Ví dụ: Giao hữu, Lượt về, Giải Tứ Hùng)',
                        labelStyle: TextStyle(color: subtitleColor),
                        focusedBorder: const UnderlineInputBorder(borderSide: BorderSide(color: beerColor)),
                      ),
                      style: TextStyle(color: textColor),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Ngày đấu: $dateStr', style: TextStyle(color: textColor, fontSize: 14)),
                              TextButton(
                                onPressed: () async {
                                  final DateTime? picked = await showDatePicker(
                                    context: context,
                                    initialDate: selectedDate,
                                    firstDate: DateTime(2025),
                                    lastDate: DateTime(2030),
                                    builder: (context, child) {
                                      return Theme(
                                        data: Theme.of(context).copyWith(
                                          colorScheme: const ColorScheme.dark(
                                            primary: beerColor,
                                            onPrimary: Colors.black,
                                            surface: Color(0xFF1E1E1E),
                                            onSurface: Colors.white,
                                          ),
                                        ),
                                        child: child!,
                                      );
                                    },
                                  );
                                  if (picked != null) {
                                    setModalState(() {
                                      selectedDate = picked;
                                    });
                                  }
                                },
                                child: const Text('Chọn ngày', style: TextStyle(color: beerColor)),
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Giờ đấu: $timeStr', style: TextStyle(color: textColor, fontSize: 14)),
                              TextButton(
                                onPressed: () async {
                                  final TimeOfDay? picked = await showTimePicker(
                                    context: context,
                                    initialTime: selectedTime,
                                    builder: (context, child) {
                                      return Theme(
                                        data: Theme.of(context).copyWith(
                                          colorScheme: const ColorScheme.dark(
                                            primary: beerColor,
                                            onPrimary: Colors.black,
                                            surface: Color(0xFF1E1E1E),
                                            onSurface: Colors.white,
                                          ),
                                        ),
                                        child: child!,
                                      );
                                    },
                                  );
                                  if (picked != null) {
                                    setModalState(() {
                                      selectedTime = picked;
                                    });
                                  }
                                },
                                child: const Text('Chọn giờ', style: TextStyle(color: beerColor)),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text('Trạng thái trận đấu:', style: TextStyle(color: subtitleColor, fontSize: 13)),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        ChoiceChip(
                          label: const Text('Sắp diễn ra'),
                          selected: status == 'upcoming',
                          onSelected: (val) {
                            if (val) setModalState(() => status = 'upcoming');
                          },
                        ),
                        const SizedBox(width: 12),
                        ChoiceChip(
                          label: const Text('Đã kết thúc'),
                          selected: status == 'past',
                          onSelected: (val) {
                            if (val) setModalState(() => status = 'past');
                          },
                        ),
                      ],
                    ),
                    if (status == 'past') ...[
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: homeScoreController,
                              decoration: InputDecoration(
                                labelText: 'Bàn thắng FC Beer',
                                labelStyle: TextStyle(color: subtitleColor),
                                focusedBorder: const UnderlineInputBorder(borderSide: BorderSide(color: beerColor)),
                              ),
                              keyboardType: TextInputType.number,
                              style: TextStyle(color: textColor),
                            ),
                          ),
                          const SizedBox(width: 20),
                          Expanded(
                            child: TextField(
                              controller: awayScoreController,
                              decoration: InputDecoration(
                                labelText: 'Bàn thắng Đối thủ',
                                labelStyle: TextStyle(color: subtitleColor),
                                focusedBorder: const UnderlineInputBorder(borderSide: BorderSide(color: beerColor)),
                              ),
                              keyboardType: TextInputType.number,
                              style: TextStyle(color: textColor),
                            ),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        onPressed: () {
                          final opponent = opponentController.text.trim();
                          final field = fieldController.text.trim();
                          final type = typeController.text.trim();
                          final homeScore = int.tryParse(homeScoreController.text.trim()) ?? 0;
                          final awayScore = int.tryParse(awayScoreController.text.trim()) ?? 0;

                          if (opponent.isEmpty || field.isEmpty || type.isEmpty) {
                            messenger.showSnackBar(
                              const SnackBar(content: Text('Vui lòng nhập đầy đủ thông tin!')),
                            );
                            return;
                          }

                          Navigator.pop(context);

                          FirebaseFirestore.instance.collection('matches').doc(matchId).update({
                            'opponent': opponent,
                            'date': dateStr,
                            'time': timeStr,
                            'field': field,
                            'type': type,
                            'status': status,
                            'homeScore': status == 'past' ? homeScore : 0,
                            'awayScore': status == 'past' ? awayScore : 0,
                          }).then((_) {
                            messenger.showSnackBar(
                              const SnackBar(
                                content: Text('Cập nhật trận đấu thành công!'),
                                backgroundColor: Colors.green,
                              ),
                            );
                          }).catchError((e) {
                            print("Lỗi sửa trận đấu: $e");
                            messenger.showSnackBar(
                              SnackBar(
                                content: Text('Không thể sửa trận đấu: $e'),
                                backgroundColor: Colors.redAccent,
                              ),
                            );
                          });
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: beerColor,
                          foregroundColor: Colors.black,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        child: const Text('CẬP NHẬT TRẬN ĐẤU', style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _confirmDeleteMatch(Map<String, dynamic> match) {
    final messenger = ScaffoldMessenger.of(context);
    final String? matchId = match['id'];
    final String opponent = match['opponent'] ?? '';

    showDialog(
      context: context,
      builder: (BuildContext context) {
        final bool isDark = Theme.of(context).brightness == Brightness.dark;
        return AlertDialog(
          backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: Colors.redAccent),
              SizedBox(width: 8),
              Text('Xóa trận đấu', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ],
          ),
          content: Text(
            'Bạn có chắc chắn muốn xóa trận đấu với "$opponent" không? Hành động này không thể hoàn tác.',
            style: TextStyle(color: isDark ? Colors.white70 : Colors.black87, fontSize: 14, height: 1.4),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('HỦY', style: TextStyle(color: Colors.grey)),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                FirebaseFirestore.instance.collection('matches').doc(matchId).delete().then((_) {
                  messenger.showSnackBar(
                    const SnackBar(
                      content: Text('Xóa trận đấu thành công!'),
                      backgroundColor: Colors.green,
                    ),
                  );
                }).catchError((e) {
                  print("Lỗi xóa trận đấu: $e");
                  messenger.showSnackBar(
                    SnackBar(
                      content: Text('Xóa thất bại: $e'),
                      backgroundColor: Colors.redAccent,
                    ),
                  );
                });
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.redAccent,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              child: const Text('XÓA', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );
  }

  void _showFinishMatchDialog(Map<String, dynamic> match) {
    final homeScoreController = TextEditingController(text: '0');
    final awayScoreController = TextEditingController(text: '0');
    final String? matchId = match['id'];
    final String opponent = match['opponent'] ?? '';
    final messenger = ScaffoldMessenger.of(context);

    showDialog(
      context: context,
      builder: (BuildContext context) {
        final bool isDark = Theme.of(context).brightness == Brightness.dark;
        return AlertDialog(
          backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Row(
            children: [
              const Icon(Icons.check_circle_outline, color: Color(0xFF4CD964)),
              const SizedBox(width: 8),
              Text(
                'Hoàn thành trận đấu',
                style: TextStyle(
                  color: isDark ? Colors.white : Colors.black,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Nhập tỷ số trận đấu với "$opponent":',
                style: TextStyle(
                  color: isDark ? Colors.white70 : Colors.black87,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: homeScoreController,
                      decoration: InputDecoration(
                        labelText: 'FC Beer',
                        labelStyle: TextStyle(color: subtitleColor),
                        focusedBorder: const UnderlineInputBorder(
                          borderSide: BorderSide(color: beerColor),
                        ),
                      ),
                      keyboardType: TextInputType.number,
                      style: TextStyle(color: textColor),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 12.0),
                    child: Text('-', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                  ),
                  Expanded(
                    child: TextField(
                      controller: awayScoreController,
                      decoration: InputDecoration(
                        labelText: opponent,
                        labelStyle: TextStyle(color: subtitleColor),
                        focusedBorder: const UnderlineInputBorder(
                          borderSide: BorderSide(color: beerColor),
                        ),
                      ),
                      keyboardType: TextInputType.number,
                      style: TextStyle(color: textColor),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('HỦY', style: TextStyle(color: Colors.grey)),
            ),
            ElevatedButton(
              onPressed: () {
                final int homeScore = int.tryParse(homeScoreController.text.trim()) ?? 0;
                final int awayScore = int.tryParse(awayScoreController.text.trim()) ?? 0;

                Navigator.pop(context);

                FirebaseFirestore.instance.collection('matches').doc(matchId).update({
                  'status': 'past',
                  'homeScore': homeScore,
                  'awayScore': awayScore,
                }).then((_) {
                  messenger.showSnackBar(
                    const SnackBar(
                      content: Text('Đã hoàn thành và cập nhật tỷ số trận đấu!'),
                      backgroundColor: Colors.green,
                    ),
                  );
                }).catchError((e) {
                  print("Lỗi hoàn thành trận đấu: $e");
                  messenger.showSnackBar(
                    SnackBar(
                      content: Text('Không thể hoàn thành trận đấu: $e'),
                      backgroundColor: Colors.redAccent,
                    ),
                  );
                });
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF4CD964),
                foregroundColor: Colors.black,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              child: const Text('HOÀN THÀNH', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );
  }
}
