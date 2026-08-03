import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../widgets/live_header.dart';

// --- MÀN HÌNH CHÍNH (FULL ĐẸP) ---
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  // Khai báo mấy màu chủ đạo để dùng cho khét
  static const Color beerColor = Color(0xFFFFC107); // Vàng Bia đẳng cấp

  bool get isDark => Theme.of(context).brightness == Brightness.dark;
  Color get primaryBg => isDark ? const Color(0xFF121212) : const Color(0xFFF5F5F5);
  Color get secondaryBg => isDark ? const Color(0xFF1E1E1E) : Colors.white;
  Color get textColor => isDark ? Colors.white : Colors.black;
  Color get subtitleColor => isDark ? Colors.white70 : const Color(0xFF454545);
  Color get borderColor => isDark ? const Color(0xFF303030) : const Color(0xFFE0E0E0);

  static const List<Map<String, String>> members = [
    {
      'name': 'Lê Xuân Hùng',
      'position': 'ĐỘI TRƯỞNG',
      'number': '10',
      'desc': 'Linh hồn của FC Beer',
      'image': 'assets/images/doitruong.jpg',
    },
    {
      'name': 'Trí Dũng',
      'position': 'THỦ MÔN',
      'number': '1',
      'desc': 'Người gác đền tin cậy',
      'image': 'assets/images/thumon.png',
    },
    {
      'name': 'Hoàng Văn Kết',
      'position': 'HẬU VỆ',
      'number': '4',
      'desc': 'Lá chắn thép kiên cường',
      'image': 'assets/images/hauve.jpg',
    },
    {
      'name': 'Đỗ Anh Lợi',
      'position': 'TIỀN VỆ',
      'number': '8',
      'desc': 'Nhạc trưởng tuyến giữa',
      'image': 'assets/images/cam.jpg',
    },
    {
      'name': 'Hoàng Trà',
      'position': 'HẬU VỆ CÁNH PHẢI',
      'number': '2',
      'desc': 'Lá chắn thép hành lang phải',
      'image': 'assets/images/hauphai.jpg',
    },
    {
      'name': 'Hữu Giang',
      'position': 'HẬU VỆ CÁNH TRÁI',
      'number': '3',
      'desc': 'Lá chắn thép hành lang trái',
      'image': 'assets/images/hautrai.jpg',
    },
    {
      'name': 'Ngọc Tuân',
      'position': 'TIỀN ĐẠO CÁNH TRÁI',
      'number': '7',
      'desc': 'Cơn lốc hành lang cánh trái',
      'image': 'assets/images/canhtrai.jpg',
    },
    {
      'name': 'Xuân Hùng',
      'position': 'TIỀN ĐẠO CÁNH PHẢI',
      'number': '11',
      'desc': 'Cơn lốc cánh phải',
      'image': 'assets/images/canhphai.jpg',
    },
    {
      'name': 'Lê Anh Hùng',
      'position': 'TIỀN ĐẠO CẮM',
      'number': '9',
      'desc': 'Sát thủ vòng cấm',
      'image': 'assets/images/st.jpg',
    },
  ];

  late final ScrollController _scrollController;
  bool _isScrolling = false;

  double _getCardWidth(BuildContext context) {
    final double screenWidth = MediaQuery.of(context).size.width;
    return screenWidth > 32 ? screenWidth - 32 : 340.0;
  }

  Timer? _autoScrollTimer;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Future.delayed(const Duration(seconds: 2), () {
        if (mounted) {
          _startAutoScroll();
        }
      });
    });
  }

  @override
  void dispose() {
    _autoScrollTimer?.cancel();
    _scrollController.dispose();
    super.dispose();
  }

  void _startAutoScroll() {
    if (_scrollController.hasClients && !_isScrolling) {
      try {
        if (_scrollController.positions.length != 1) return;
        final position = _scrollController.position;
        if (!position.hasContentDimensions) return;
        
        _isScrolling = true;
        final double cardWidth = _getCardWidth(context);
        final double itemWidth = cardWidth + 12;
        final double cycleWidth = members.length * itemWidth;
        
        final current = _scrollController.offset;
        if (current >= cycleWidth * 80) {
          _scrollController.jumpTo(current - cycleWidth * 40);
        }
        
        // Speed is constant: 80 pixels per second.
        // 1,000,000 pixels / 80 px/s = 12,500 seconds.
        _scrollController.animateTo(
          _scrollController.offset + 1000000.0,
          duration: const Duration(seconds: 12500),
          curve: Curves.linear,
        ).then((_) {
          if (_isScrolling && mounted) {
            _isScrolling = false;
            // Break the microtask loop with a safe delay
            Future.delayed(const Duration(milliseconds: 100), () {
              if (mounted) {
                _startAutoScroll();
              }
            });
          }
        }).catchError((e) {
          _isScrolling = false;
        });
      } catch (e) {
        _isScrolling = false;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: primaryBg,

      // PHẦN RUỘT CHÍNH CỦA APP
      body: SafeArea(
        child: StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance.collection('matches').snapshots(),
          builder: (context, snapshot) {
            List<Map<String, dynamic>> pastMatches = [];

            if (snapshot.hasData && snapshot.data != null) {
              for (var doc in snapshot.data!.docs) {
                final data = doc.data() as Map<String, dynamic>;
                if (data['status'] == 'past') {
                  final int homeScore = data['homeScore'] ?? 0;
                  final int awayScore = data['awayScore'] ?? 0;
                  final String opponent = data['opponent'] ?? 'Đối thủ';
                  final String date = data['date'] ?? '';

                  pastMatches.add({
                    'homeTeam': 'FC Beer',
                    'awayTeam': opponent,
                    'homeScore': homeScore,
                    'awayScore': awayScore,
                    'date': date,
                    'isWin': homeScore > awayScore,
                  });
                }
              }
              try {
                pastMatches.sort((a, b) {
                  final aParts = (a['date'] as String).split('/');
                  final bParts = (b['date'] as String).split('/');
                  if (aParts.length == 3 && bParts.length == 3) {
                    final aDate = DateTime(int.parse(aParts[2]), int.parse(aParts[1]), int.parse(aParts[0]));
                    final bDate = DateTime(int.parse(bParts[2]), int.parse(bParts[1]), int.parse(bParts[0]));
                    return bDate.compareTo(aDate);
                  }
                  return (b['date'] as String).compareTo(a['date'] as String);
                });
              } catch (_) {}

              if (pastMatches.length > 10) {
                pastMatches = pastMatches.sublist(0, 10);
              }
            }

            return SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 1. HEADER (Chào HLV + Chuông)
                    const LiveHeader(),
                    const SizedBox(height: 24),

                    // 2. HÌNH ẢNH ĐỘI BÓNG
                    Text(
                      'Chào mừng bạn đến với đội bóng FC Beer',
                      style: TextStyle(
                        color: textColor,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _buildTeamPhotoCard(),
                    const SizedBox(height: 16),

                    // Giới thiệu qua về đội
                    Text(
                      'Giới thiệu qua về đội',
                      style: TextStyle(
                        color: textColor,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _buildTeamIntroCard(),
                    const SizedBox(height: 24),

                    // 4. Lịch sử trận đấu (Khu vực trượt ngang)
                    Text(
                      'Lịch sử trận đấu',
                      style: TextStyle(
                        color: textColor,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _buildMatchHistorySection(pastMatches),
                    const SizedBox(height: 24),
                    Text(
                      'Biểu đồ trận đấu',
                      style: TextStyle(
                        color: textColor,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _buildWinLossChart(pastMatches),
                    const SizedBox(height: 24),
                    Text(
                      'Thành viên cốt cán của FC Beer',
                      style: TextStyle(
                        color: textColor,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _buildCoreMembersSection(context),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  // --- MẤY HÀM XÂY DỰNG CHI TIẾT ---

  Widget _buildWinLossChart(List<Map<String, dynamic>> pastMatches) {
    int wins = 0;
    int draws = 0;
    int losses = 0;

    for (var match in pastMatches) {
      final homeScore = match['homeScore'] as int;
      final awayScore = match['awayScore'] as int;
      
      if (homeScore == awayScore) {
        draws++;
      } else if (homeScore > awayScore) {
        wins++;
      } else {
        losses++;
      }
    }

    final int total = wins + draws + losses;
    final double winRate = total > 0 ? (wins / total) * 100 : 0.0;
    final double drawRate = total > 0 ? (draws / total) * 100 : 0.0;
    final double lossRate = total > 0 ? (losses / total) * 100 : 0.0;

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
            'Thống kê tỷ lệ Thắng - Hòa - Thua',
            style: TextStyle(
              color: textColor,
              fontSize: 15,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              // Biểu đồ tròn
              Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: 120,
                    height: 120,
                    child: CustomPaint(
                      painter: WinLossPainter(
                        wins: wins,
                        draws: draws,
                        losses: losses,
                      ),
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${winRate.toStringAsFixed(0)}%',
                        style: TextStyle(
                          color: textColor,
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const Text(
                        'Thắng',
                        style: TextStyle(
                          color: Colors.grey,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(width: 24),
              // Các thông số chi tiết
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildChartLegendItem(
                      color: const Color(0xFF4CD964),
                      label: 'Thắng',
                      count: wins,
                      percentage: winRate,
                    ),
                    const SizedBox(height: 8),
                    _buildChartLegendItem(
                      color: beerColor,
                      label: 'Hòa',
                      count: draws,
                      percentage: drawRate,
                    ),
                    const SizedBox(height: 8),
                    _buildChartLegendItem(
                      color: const Color(0xFFFF3B30),
                      label: 'Thua',
                      count: losses,
                      percentage: lossRate,
                    ),
                    Divider(color: borderColor, height: 16, thickness: 0.5),
                    Text(
                      'Tổng số trận đã đấu: $total trận',
                      style: TextStyle(
                        color: subtitleColor,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildChartLegendItem({
    required Color color,
    required String label,
    required int count,
    required double percentage,
  }) {
    return Row(
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 8),
        Text(
          label,
          style: TextStyle(
            color: subtitleColor,
            fontSize: 12,
          ),
        ),
        const Spacer(),
        Text(
          '$count trận (${percentage.toStringAsFixed(0)}%)',
          style: TextStyle(
            color: textColor,
            fontSize: 12,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildTeamPhotoCard() {
    // Kéo cái ảnh nhậu từ folder assets/images/nhau.jpg lên đây
    return Container(
      height: 200, // Chiều cao thẻ
      width: double.infinity, // Rộng full màn
      decoration: BoxDecoration(
        color: secondaryBg,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.5), blurRadius: 10),
        ],
        image: const DecorationImage(
          image: AssetImage(
            'assets/images/nhau.jpg',
          ), // Đọc ảnh từ kho local này
          fit: BoxFit.cover, // Cắt cúp ảnh cho vừa khung
        ),
      ),
    );
  }

  Widget _buildMatchHistorySection(List<Map<String, dynamic>> pastMatches) {
    if (pastMatches.isEmpty) {
      return Container(
        width: double.infinity,
        height: 100,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: secondaryBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: borderColor, width: 1),
        ),
        child: Text(
          'Chưa có lịch sử đấu',
          style: TextStyle(color: subtitleColor, fontSize: 13, fontStyle: FontStyle.italic),
        ),
      );
    }
    return SizedBox(
      height: 120,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: pastMatches.length,
        separatorBuilder: (context, index) => const SizedBox(width: 16),
        itemBuilder: (context, index) {
          return _buildMatchHistoryCard(pastMatches[index]);
        },
      ),
    );
  }

  Widget _buildMatchHistoryCard(Map<String, dynamic> match) {
    final bool isWin = match['isWin'] ?? false;
    final bool isDraw = match['homeScore'] == match['awayScore'];

    Color statusColor = Colors.grey;
    String statusText = 'Hòa';
    if (!isDraw) {
      if (isWin) {
        statusColor = const Color(0xFF4CD964); // Thắng -> Xanh lá cây
        statusText = 'Thắng';
      } else {
        statusColor = const Color(0xFFFF3B30); // Thua -> Đỏ
        statusText = 'Thua';
      }
    }

    return Container(
      width: 250,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: secondaryBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor, width: 1),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            match['date'],
            style: const TextStyle(color: Colors.grey, fontSize: 11),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Expanded(
                child: Text(
                  match['homeTeam'],
                  textAlign: TextAlign.end,
                  style: TextStyle(
                    color: textColor,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 12),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: isDraw
                      ? (isDark ? Colors.grey[800] : Colors.grey[300])
                      : (isWin
                            ? const Color(0xFF4CD964).withValues(alpha: 0.15)
                            : const Color(0xFFFF3B30).withValues(alpha: 0.15)),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${match['homeScore']} - ${match['awayScore']}',
                  style: TextStyle(
                    color: isDraw
                        ? textColor
                        : (isWin
                              ? const Color(0xFF4CD964)
                              : const Color(0xFFFF3B30)),
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  match['awayTeam'],
                  textAlign: TextAlign.start,
                  style: TextStyle(
                    color: textColor,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            statusText,
            style: TextStyle(
              color: statusColor,
              fontSize: 11,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTeamIntroCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: secondaryBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor, width: 1),
      ),
      child: Text(
        'FC Beer - đội bóng đá bằng đam mê, thắng bằng niềm tin và thua bằng lý do “sân trơn bóng nặng”. Vào sân thì như Champions League, đá được 10 phút bắt đầu xin thay người vì tụt đường huyết 😂',
        style: TextStyle(color: subtitleColor, fontSize: 14, height: 1.5),
      ),
    );
  }

  Widget _buildCoreMembersSection(BuildContext context) {
    final double cardWidth = _getCardWidth(context);

    return SizedBox(
      height: 180,
      child: NotificationListener<ScrollNotification>(
        onNotification: (notification) {
          if (notification is ScrollStartNotification) {
            _isScrolling = false;
            _autoScrollTimer?.cancel();
          } else if (notification is UserScrollNotification) {
            if (notification.direction == ScrollDirection.idle) {
              _isScrolling = false;
              _autoScrollTimer?.cancel();
              _autoScrollTimer = Timer(const Duration(milliseconds: 1500), () {
                if (mounted) {
                  _startAutoScroll();
                }
              });
            } else {
              _isScrolling = false;
              _autoScrollTimer?.cancel();
            }
          }
          return false;
        },
        child: ListView.separated(
          controller: _scrollController,
          padding: EdgeInsets.zero,
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          itemCount: members.length * 100,
          separatorBuilder: (context, index) => const SizedBox(width: 12),
          itemBuilder: (context, index) {
            final member = members[index % members.length];
            return _buildMemberCard(
              name: member['name']!,
              position: member['position']!,
              number: member['number']!,
              desc: member['desc']!,
              image: member['image']!,
              cardWidth: cardWidth,
            );
          },
        ),
      ),
    );
  }

  Widget _buildMemberCard({
    required String name,
    required String position,
    required String number,
    required String desc,
    required String image,
    required double cardWidth,
  }) {
    return Container(
      width: cardWidth,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: secondaryBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderColor, width: 1.5),
      ),
      child: Row(
        children: [
          Container(
            width: 150,
            height: 150,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: beerColor, width: 1.5),
              image: DecorationImage(
                image: AssetImage(image),
                fit: BoxFit.cover,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  name,
                  style: TextStyle(
                    color: textColor,
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 6),
                Text(
                  'Số áo: $number',
                  style: TextStyle(
                    color: textColor,
                    fontSize: 23,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  position,
                  style: const TextStyle(
                    color: beerColor,
                    fontSize: 21,
                    fontWeight: FontWeight.normal,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  desc,
                  style: TextStyle(
                    color: subtitleColor,
                    fontSize: 17,
                    fontWeight: FontWeight.normal,
                    height: 1.3,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class WinLossPainter extends CustomPainter {
  final int wins;
  final int draws;
  final int losses;

  WinLossPainter({required this.wins, required this.draws, required this.losses});

  @override
  void paint(Canvas canvas, Size size) {
    final int total = wins + draws + losses;
    if (total == 0) {
      final Paint paint = Paint()
        ..color = Colors.grey[800]!
        ..style = PaintingStyle.stroke
        ..strokeWidth = 14.0;
      canvas.drawCircle(Offset(size.width / 2, size.height / 2), size.width / 2 - 7, paint);
      return;
    }

    final double winAngle = (wins / total) * 2 * 3.141592653589793;
    final double drawAngle = (draws / total) * 2 * 3.141592653589793;
    final double lossAngle = (losses / total) * 2 * 3.141592653589793;

    final Rect rect = Rect.fromCircle(
      center: Offset(size.width / 2, size.height / 2),
      radius: size.width / 2 - 8,
    );

    final Paint paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14.0
      ..strokeCap = StrokeCap.butt;

    double startAngle = -3.141592653589793 / 2; // Bắt đầu từ 12h

    // 1. Thắng (Xanh lá)
    if (wins > 0) {
      paint.color = const Color(0xFF4CD964);
      canvas.drawArc(rect, startAngle, winAngle, false, paint);
      startAngle += winAngle;
    }

    // 2. Hòa (Vàng bia)
    if (draws > 0) {
      paint.color = const Color(0xFFFFC107);
      canvas.drawArc(rect, startAngle, drawAngle, false, paint);
      startAngle += drawAngle;
    }

    // 3. Thua (Đỏ)
    if (losses > 0) {
      paint.color = const Color(0xFFFF3B30);
      canvas.drawArc(rect, startAngle, lossAngle, false, paint);
      startAngle += lossAngle;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
