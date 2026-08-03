import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:convert';

class TeamScreen extends StatefulWidget {
  const TeamScreen({super.key});

  @override
  State<TeamScreen> createState() => _TeamScreenState();
}

class _TeamScreenState extends State<TeamScreen> {
  bool _showIntro = true; // Bật "Giới thiệu đội" làm mặc định
  late final PageController _pageController;
  int _currentPage = 0;

  static const Color beerColor = Color(0xFFFFC107); // Vàng Bia đẳng cấp

  bool get isDark => Theme.of(context).brightness == Brightness.dark;
  Color get primaryBg =>
      isDark ? const Color(0xFF121212) : const Color(0xFFF5F5F5);
  Color get secondaryBg => isDark ? const Color(0xFF1E1E1E) : Colors.white;
  Color get textColor => isDark ? Colors.white : Colors.black;
  Color get subtitleColor => isDark ? Colors.white70 : const Color(0xFF454545);
  Color get borderColor =>
      isDark ? const Color(0xFF303030) : const Color(0xFFE0E0E0);

  final List<String> _images = const [
    'assets/images/nhau.jpg',
    'assets/images/nhau2.jpg',
    'assets/images/nhau3.jpg',
    'assets/images/nhau4.jpg',
    'assets/images/nhau5.jpg',
    'assets/images/nhau6.jpg',
    'assets/images/nhau7.jpg',
  ];

  static const List<Map<String, String>> players = [
    {
      'role': 'Thủ môn',
      'name': 'Nguyễn Đức Viễn',
      'image': 'assets/images/thumon.png',
      'number': '1',
      'desc': 'Người gác đền tin cậy, phản xạ cực nhạy',
    },
    {
      'role': 'Hậu vệ cánh trái',
      'name': 'Huynguyen',
      'image': 'assets/images/hautrai.jpg',
      'number': '5',
      'desc': 'Lá chắn thép hành lang cánh trái',
    },
    {
      'role': 'Hậu vệ',
      'name': 'Dương Hoàng Anh',
      'image': 'assets/images/hauve.jpg',
      'number': '3',
      'desc': 'Trụ cột thép kiên cường, cản phá chuẩn xác',
    },
    {
      'role': 'Hậu vệ cánh phải',
      'name': 'Lợi Mssi',
      'image': 'assets/images/hauphai.jpg',
      'number': '17',
      'desc': 'Đôi cánh hành lang cánh phải bền bỉ',
    },
    {
      'role': 'Tiền vệ trung tâm',
      'name': 'Hoàng Trà',
      'image': 'assets/images/cam.jpg',
      'number': '11',
      'desc': 'Nhạc trưởng hào hoa tuyến giữa',
    },
    {
      'role': 'Tiền đạo cánh trái',
      'name': 'Hữu Giang',
      'image': 'assets/images/canhtrai.jpg',
      'number': '20',
      'desc': 'Cơn lốc hành lang cánh trái, kỹ thuật khéo léo',
    },
    {
      'role': 'Tiền đạo cánh phải',
      'name': 'Hunglee',
      'image': 'assets/images/canhphai.jpg',
      'number': '9',
      'desc': 'Tốc độ xé gió bên cánh phải',
    },
    {
      'role': 'Tiền đạo cắm',
      'name': 'Hùng Anh',
      'image': 'assets/images/st.jpg',
      'number': '22',
      'desc': 'Sát thủ vòng cấm, dứt điểm đa dạng',
    },
  ];

  bool _isAdmin = false;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _checkRole();
  }

  Future<void> _checkRole() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        final doc = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .get();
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
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: primaryBg,
      appBar: AppBar(
        backgroundColor: secondaryBg,
        title: Text(
          'FC Beer',
          style: TextStyle(
            color: textColor,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        automaticallyImplyLeading: false, // Vì là Tab chính, không cần nút back
        elevation: 0,
      ),
      body: Column(
        children: [
          // 2 NÚT NẰM NGANG Ở TRÊN CÙNG
          Padding(
            padding: const EdgeInsets.only(
              left: 16.0,
              right: 16.0,
              top: 16.0,
              bottom: 8.0,
            ),
            child: Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      setState(() {
                        _showIntro = true;
                      });
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        color: _showIntro ? beerColor : secondaryBg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: _showIntro ? beerColor : borderColor,
                          width: 1,
                        ),
                      ),
                      child: Text(
                        'Giới thiệu đội',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: _showIntro ? Colors.black : subtitleColor,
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
                        _showIntro = false;
                      });
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        color: !_showIntro ? beerColor : secondaryBg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: !_showIntro ? beerColor : borderColor,
                          width: 1,
                        ),
                      ),
                      child: Text(
                        'Danh sách đội bóng',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: !_showIntro ? Colors.black : subtitleColor,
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

          // PHẦN NỘI DUNG CHUYỂN ĐỔI
          Expanded(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: _showIntro ? _buildIntroTab() : _buildSquadTab(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // TAB 1: GIỚI THIỆU ĐỘI
  Widget _buildIntroTab() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 1. BANNER HÌNH ẢNH (SLIDER CUỘN NGANG)
        Stack(
          alignment: Alignment.bottomCenter,
          children: [
            Container(
              height: 200,
              width: double.infinity,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: PageView.builder(
                  controller: _pageController,
                  onPageChanged: (int index) {
                    setState(() {
                      _currentPage = index;
                    });
                  },
                  itemCount: _images.length,
                  itemBuilder: (context, index) {
                    return Image.asset(
                      _images[index],
                      fit: BoxFit.cover,
                      width: double.infinity,
                    );
                  },
                ),
              ),
            ),
            // Các chấm chỉ vị trí ảnh (Indicators)
            Positioned(
              bottom: 12,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  _images.length,
                  (index) => AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    height: 8,
                    width: _currentPage == index ? 24 : 8,
                    decoration: BoxDecoration(
                      color: _currentPage == index ? beerColor : Colors.white54,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),

        // 2. TÊN ĐỘI BÓNG & SLOGAN
        const Text(
          'FC BEER',
          style: TextStyle(
            color: beerColor,
            fontSize: 28,
            fontWeight: FontWeight.w900,
            letterSpacing: 2,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Đam mê bất tận - Nhậu nhẹt bất bại',
          style: TextStyle(
            color: Colors.grey,
            fontSize: 14,
            fontStyle: FontStyle.italic,
          ),
        ),
        Divider(color: borderColor, height: 32, thickness: 0.5),

        // 3. THÔNG TIN CHUNG
        _buildSectionTitle('Thông Tin Đội Bóng'),
        const SizedBox(height: 12),
        _buildInfoRow(Icons.calendar_today, 'Ngày thành lập', '2015'),
        _buildInfoRow(Icons.place, 'Sân nhà', 'Sân Nguyễn Dương'),
        _buildInfoRow(
          Icons.sports_soccer,
          'Màu áo truyền thống',
          'Màu Trắng và Xanh Nhạt',
        ),
        const SizedBox(height: 24),

        // 4. TRIẾT LÝ BÓNG ĐÁ ĐỈNH CAO
        _buildSectionTitle('Triết Lý Bóng Đá'),
        const SizedBox(height: 12),
        _buildPhilosophyCard(
          'Đam mê & Niềm tin',
          'FC Beer đá bằng đam mê, thắng bằng niềm tin kiên định. Khi ra sân, tinh thần luôn rực cháy như Champions League!',
        ),
        const SizedBox(height: 12),
        _buildPhilosophyCard(
          'Chiến thuật "Sân trơn bóng nặng"',
          'Mọi trận thua đều có lý do chính đáng và cực kỳ khoa học. Luôn chuẩn bị sẵn lý do trước khi tiếng còi khai cuộc vang lên.',
        ),
        const SizedBox(height: 12),
        _buildPhilosophyCard(
          'Thể lực "10 phút"',
          'Bùng nổ mãnh liệt trong 10 phút đầu tiên, sau đó bắt đầu xin thay người vì tụt đường huyết. Sức khỏe là vàng!',
        ),
      ],
    );
  }

  // TAB 2: DANH SÁCH ĐỘI BÓNG
  Widget _buildSquadTab() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_isAdmin) ...[
          _buildAdminControls(),
          const SizedBox(height: 24),
        ] else ...[
          // 1. SƠ ĐỒ CHIẾN THUẬT MINI
          Text(
            'Sơ Đồ Chiến Thuật (4-3-3)',
            style: TextStyle(
              color: textColor,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            height: 380,
            width: double.infinity,
            decoration: BoxDecoration(
              color: secondaryBg,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: borderColor, width: 1),
              image: const DecorationImage(
                image: NetworkImage(
                  'https://images.unsplash.com/photo-1508098682722-e99c43a406b2?q=80&w=600&auto=format&fit=crop',
                ), // Ảnh nền sân bóng
                opacity: 0.15,
                fit: BoxFit.cover,
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 10),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Tiền đạo (ST, LW, RW)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildTacticalNode('LW', 'canhtrai.jpg', beerColor),
                      _buildTacticalNode('ST', 'st.jpg', Colors.redAccent),
                      _buildTacticalNode('RW', 'canhphai.jpg', beerColor),
                    ],
                  ),
                  // Tiền vệ (CAM/CM)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _buildTacticalNode('CM', 'cam.jpg', Colors.blueAccent),
                    ],
                  ),
                  // Hậu vệ (LB, CB, RB)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildTacticalNode('LB', 'hautrai.jpg', beerColor),
                      _buildTacticalNode('CB', 'hauve.jpg', Colors.green),
                      _buildTacticalNode('RB', 'hauphai.jpg', beerColor),
                    ],
                  ),
                  // Thủ môn (GK)
                  _buildTacticalNode(
                    'GK',
                    'thumon.png',
                    Colors.purpleAccent,
                    isPng: true,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
        ],

        // 2. DANH SÁCH CHI TIẾT
        Text(
          'Danh Sách Cầu Thủ',
          style: TextStyle(
            color: textColor,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance.collection('users').snapshots(),
          builder: (context, snapshot) {
            if (snapshot.hasError ||
                !snapshot.hasData ||
                snapshot.data!.docs.isEmpty) {
              return _buildSquadList(players);
            }
            final List<Map<String, String>> dbPlayers = [];
            for (var doc in snapshot.data!.docs) {
              final data = doc.data() as Map<String, dynamic>;
              final String status = data['status'] ?? 'active';
              if (status == 'deleted') continue;
              final String name = data['name'] ?? '';
              final String position = data['position'] ?? 'Cầu thủ';
              final String jerseyNumber = data['jerseyNumber'] ?? '';
              final String phone = data['phone'] ?? '';
              final String email = data['email'] ?? '';
              final String? avatarUrl = data['avatarUrl'] ?? data['image'];

              String image = 'assets/images/hauve.jpg';
              String posLower = position.toLowerCase();
              if (posLower.contains('môn') || posLower.contains('gk')) {
                image = 'assets/images/thumon.png';
              } else if (posLower.contains('trái') &&
                  (posLower.contains('hậu') || posLower.contains('cánh'))) {
                image = 'assets/images/hautrai.jpg';
              } else if (posLower.contains('phải') &&
                  (posLower.contains('hậu') || posLower.contains('cánh'))) {
                image = 'assets/images/hauphai.jpg';
              } else if (posLower.contains('trung vệ') ||
                  posLower.contains('cb') ||
                  posLower.contains('hậu vệ')) {
                image = 'assets/images/hauve.jpg';
              } else if (posLower.contains('tấn công') ||
                  posLower.contains('tiền vệ') ||
                  posLower.contains('cam') ||
                  posLower.contains('cm')) {
                image = 'assets/images/cam.jpg';
              } else if (posLower.contains('cánh trái') ||
                  posLower.contains('lw')) {
                image = 'assets/images/canhtrai.jpg';
              } else if (posLower.contains('cánh phải') ||
                  posLower.contains('rw')) {
                image = 'assets/images/canhphai.jpg';
              } else if (posLower.contains('tiền đạo') ||
                  posLower.contains('st')) {
                image = 'assets/images/st.jpg';
              }

              dbPlayers.add({
                'id': doc.id,
                'role': position,
                'name': name,
                'image': image,
                'avatarUrl': avatarUrl ?? '',
                'number': jerseyNumber,
                'phone': phone,
                'email': email,
                'desc': 'SĐT: $phone | Email: $email',
                'status': data['status'] ?? 'active',
              });
            }
            return _buildSquadList(dbPlayers.isEmpty ? players : dbPlayers);
          },
        ),
      ],
    );
  }

  ImageProvider _getAvatarProvider(String? avatarUrl, String fallbackAsset) {
    if (avatarUrl == null || avatarUrl.trim().isEmpty) {
      return AssetImage(fallbackAsset);
    }
    final String cleanedUrl = avatarUrl.trim();
    if (cleanedUrl.startsWith('data:image/')) {
      try {
        final base64Str = cleanedUrl.split(',').last;
        return MemoryImage(base64Decode(base64Str));
      } catch (e) {
        print("Error decoding base64 avatar: $e");
        return AssetImage(fallbackAsset);
      }
    }
    if (cleanedUrl.startsWith('http')) {
      return NetworkImage(cleanedUrl);
    }
    return AssetImage(cleanedUrl);
  }

  Widget _buildSquadList(List<Map<String, String>> playerList) {
    final String currentUid = FirebaseAuth.instance.currentUser?.uid ?? '';
    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: playerList.length,
      separatorBuilder: (context, index) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final player = playerList[index];
        final String? playerId = player['id'];
        final String status = player['status'] ?? 'active';
        final bool isDeleted = status == 'deleted';
        final bool canModify =
            _isAdmin && playerId != null && playerId.isNotEmpty && !isDeleted;
        final bool isSelf = playerId == currentUid;
        final String? avatarUrl = player['avatarUrl'];

        final ImageProvider imgProvider = _getAvatarProvider(
          avatarUrl,
          player['image'] ?? 'assets/images/hauve.jpg',
        );

        Widget content = Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: secondaryBg,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isDeleted
                  ? Colors.redAccent.withValues(alpha: 0.3)
                  : borderColor,
              width: 1,
            ),
          ),
          child: Row(
            children: [
              // Ảnh đại diện cầu thủ
              Container(
                width: 55,
                height: 55,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isDeleted ? Colors.grey : beerColor,
                    width: 1.5,
                  ),
                  image: DecorationImage(image: imgProvider, fit: BoxFit.cover),
                ),
              ),
              const SizedBox(width: 16),
              // Thông tin
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        if (player['number'] != null &&
                            player['number']!.isNotEmpty) ...[
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: isDeleted
                                  ? Colors.grey.withValues(alpha: 0.2)
                                  : beerColor.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(
                                color: isDeleted ? Colors.grey : beerColor,
                                width: 0.5,
                              ),
                            ),
                            child: Text(
                              '#${player['number']}',
                              style: TextStyle(
                                color: isDeleted ? Colors.grey : beerColor,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                        ],
                        Text(
                          player['role']!.toUpperCase(),
                          style: TextStyle(
                            color: isDeleted ? Colors.grey : beerColor,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.0,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      player['name']!,
                      style: TextStyle(
                        color: isDeleted ? Colors.grey : textColor,
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      player['desc']!,
                      style: TextStyle(
                        color: isDeleted ? Colors.grey[600] : subtitleColor,
                        fontSize: 12,
                      ),
                    ),
                    if (isDeleted) ...[
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          const Icon(
                            Icons.remove_circle_outline,
                            color: Colors.redAccent,
                            size: 14,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              'Đội trưởng đã xóa thành viên khỏi đội bóng',
                              style: TextStyle(
                                color: Colors.redAccent.withValues(alpha: 0.8),
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              if (canModify) ...[
                IconButton(
                  icon: const Icon(Icons.edit, color: beerColor, size: 20),
                  onPressed: () => _showEditPlayerBottomSheet(player),
                  constraints: const BoxConstraints(),
                  padding: const EdgeInsets.all(8),
                ),
                if (!isSelf)
                  IconButton(
                    icon: const Icon(
                      Icons.delete,
                      color: Colors.redAccent,
                      size: 20,
                    ),
                    onPressed: () => _confirmDeletePlayer(player),
                    constraints: const BoxConstraints(),
                    padding: const EdgeInsets.all(8),
                  ),
              ],
            ],
          ),
        );

        if (isDeleted) {
          content = Opacity(opacity: 0.4, child: content);
        }

        return content;
      },
    );
  }

  // HÀM HỖ TRỢ TAB GIỚI THIỆU
  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: TextStyle(
        color: textColor,
        fontSize: 18,
        fontWeight: FontWeight.bold,
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Row(
        children: [
          Icon(icon, color: beerColor, size: 20),
          const SizedBox(width: 12),
          Text('$label:', style: TextStyle(color: subtitleColor, fontSize: 14)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                color: textColor,
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPhilosophyCard(String title, String content) {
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
          Row(
            children: [
              const Icon(Icons.star, color: beerColor, size: 18),
              const SizedBox(width: 8),
              Text(
                title,
                style: TextStyle(
                  color: textColor,
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            content,
            style: TextStyle(color: subtitleColor, fontSize: 13, height: 1.4),
          ),
        ],
      ),
    );
  }

  Widget _buildTacticalNode(
    String position,
    String imageName,
    Color roleColor, {
    bool isPng = false,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: roleColor, width: 2),
            boxShadow: [
              BoxShadow(
                color: roleColor.withValues(alpha: 0.4),
                blurRadius: 8,
                spreadRadius: 1,
              ),
            ],
            image: DecorationImage(
              image: AssetImage('assets/images/$imageName'),
              fit: BoxFit.cover,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.7),
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: roleColor, width: 0.5),
          ),
          child: Text(
            position,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 10,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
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
            'Bảng Quản Trị Đội Bóng (Admin Only)',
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
              onPressed: _showAddPlayerBottomSheet,
              icon: const Icon(Icons.add, size: 18),
              label: const Text(
                'THÊM CẦU THỦ MỚI',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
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
                  'Nhấn vào biểu tượng sửa (bút chì) hoặc xóa (thùng rác) trực tiếp trên thẻ cầu thủ bên dưới để cập nhật danh sách.',
                  style: TextStyle(
                    color: subtitleColor,
                    fontSize: 11,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showAddPlayerBottomSheet() {
    final nameController = TextEditingController();
    final numberController = TextEditingController();
    final positionController = TextEditingController();
    final phoneController = TextEditingController();
    final emailController = TextEditingController();
    final messenger = ScaffoldMessenger.of(context);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: secondaryBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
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
                  'Thêm Cầu Thủ Mới',
                  style: TextStyle(
                    color: textColor,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: nameController,
                  decoration: InputDecoration(
                    labelText: 'Tên cầu thủ',
                    labelStyle: TextStyle(color: subtitleColor),
                    focusedBorder: const UnderlineInputBorder(
                      borderSide: BorderSide(color: beerColor),
                    ),
                  ),
                  style: TextStyle(color: textColor),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: numberController,
                  decoration: InputDecoration(
                    labelText: 'Số áo (Ví dụ: 10)',
                    labelStyle: TextStyle(color: subtitleColor),
                    focusedBorder: const UnderlineInputBorder(
                      borderSide: BorderSide(color: beerColor),
                    ),
                  ),
                  keyboardType: TextInputType.number,
                  style: TextStyle(color: textColor),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: positionController,
                  decoration: InputDecoration(
                    labelText: 'Vị trí (Ví dụ: Tiền đạo cắm, GK, Hậu vệ)',
                    labelStyle: TextStyle(color: subtitleColor),
                    focusedBorder: const UnderlineInputBorder(
                      borderSide: BorderSide(color: beerColor),
                    ),
                  ),
                  style: TextStyle(color: textColor),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: phoneController,
                  decoration: InputDecoration(
                    labelText: 'Số điện thoại',
                    labelStyle: TextStyle(color: subtitleColor),
                    focusedBorder: const UnderlineInputBorder(
                      borderSide: BorderSide(color: beerColor),
                    ),
                  ),
                  keyboardType: TextInputType.phone,
                  style: TextStyle(color: textColor),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: emailController,
                  decoration: InputDecoration(
                    labelText: 'Email',
                    labelStyle: TextStyle(color: subtitleColor),
                    focusedBorder: const UnderlineInputBorder(
                      borderSide: BorderSide(color: beerColor),
                    ),
                  ),
                  keyboardType: TextInputType.emailAddress,
                  style: TextStyle(color: textColor),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: () {
                      final name = nameController.text.trim();
                      final number = numberController.text.trim();
                      final position = positionController.text.trim();
                      final phone = phoneController.text.trim();
                      final email = emailController.text.trim();

                      if (name.isEmpty || position.isEmpty) {
                        messenger.showSnackBar(
                          const SnackBar(
                            content: Text('Vui lòng nhập tên và vị trí!'),
                          ),
                        );
                        return;
                      }

                      Navigator.pop(context);

                      FirebaseFirestore.instance
                          .collection('users')
                          .add({
                            'name': name,
                            'jerseyNumber': number,
                            'position': position,
                            'phone': phone,
                            'email': email,
                            'role': 'user',
                            'avatarUrl': 'assets/images/logo.jpg',
                            'createdAt': FieldValue.serverTimestamp(),
                          })
                          .then((_) {
                            messenger.showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Thêm cầu thủ lên Firestore thành công!',
                                ),
                                backgroundColor: Colors.green,
                              ),
                            );
                          })
                          .catchError((e) {
                            print("Lỗi thêm cầu thủ: $e");
                            messenger.showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Không thể ghi lên Firestore: $e',
                                ),
                                backgroundColor: Colors.redAccent,
                              ),
                            );
                          });
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: beerColor,
                      foregroundColor: Colors.black,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'THÊM CẦU THỦ',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showEditPlayerBottomSheet(Map<String, String> player) {
    final nameController = TextEditingController(text: player['name']);
    final numberController = TextEditingController(text: player['number']);
    final positionController = TextEditingController(text: player['role']);
    final phoneController = TextEditingController(text: player['phone']);
    final emailController = TextEditingController(text: player['email']);
    final messenger = ScaffoldMessenger.of(context);
    final String? docId = player['id'];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: secondaryBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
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
                  'Chỉnh Sửa Cầu Thủ',
                  style: TextStyle(
                    color: textColor,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: nameController,
                  decoration: InputDecoration(
                    labelText: 'Tên cầu thủ',
                    labelStyle: TextStyle(color: subtitleColor),
                    focusedBorder: const UnderlineInputBorder(
                      borderSide: BorderSide(color: beerColor),
                    ),
                  ),
                  style: TextStyle(color: textColor),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: numberController,
                  decoration: InputDecoration(
                    labelText: 'Số áo (Ví dụ: 10)',
                    labelStyle: TextStyle(color: subtitleColor),
                    focusedBorder: const UnderlineInputBorder(
                      borderSide: BorderSide(color: beerColor),
                    ),
                  ),
                  keyboardType: TextInputType.number,
                  style: TextStyle(color: textColor),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: positionController,
                  decoration: InputDecoration(
                    labelText: 'Vị trí (Ví dụ: Tiền đạo cắm, GK, Hậu vệ)',
                    labelStyle: TextStyle(color: subtitleColor),
                    focusedBorder: const UnderlineInputBorder(
                      borderSide: BorderSide(color: beerColor),
                    ),
                  ),
                  style: TextStyle(color: textColor),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: phoneController,
                  enabled: false,
                  decoration: InputDecoration(
                    labelText: 'Số điện thoại (Chỉ đọc)',
                    labelStyle: TextStyle(color: subtitleColor),
                    focusedBorder: const UnderlineInputBorder(
                      borderSide: BorderSide(color: beerColor),
                    ),
                  ),
                  keyboardType: TextInputType.phone,
                  style: TextStyle(color: textColor.withValues(alpha: 0.6)),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: emailController,
                  enabled: false,
                  decoration: InputDecoration(
                    labelText: 'Email (Chỉ đọc)',
                    labelStyle: TextStyle(color: subtitleColor),
                    focusedBorder: const UnderlineInputBorder(
                      borderSide: BorderSide(color: beerColor),
                    ),
                  ),
                  keyboardType: TextInputType.emailAddress,
                  style: TextStyle(color: textColor.withValues(alpha: 0.6)),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: () {
                      final name = nameController.text.trim();
                      final number = numberController.text.trim();
                      final position = positionController.text.trim();
                      final phone = phoneController.text.trim();
                      final email = emailController.text.trim();

                      if (name.isEmpty || position.isEmpty) {
                        messenger.showSnackBar(
                          const SnackBar(
                            content: Text('Vui lòng nhập tên và vị trí!'),
                          ),
                        );
                        return;
                      }

                      Navigator.pop(context);

                      FirebaseFirestore.instance
                          .collection('users')
                          .doc(docId)
                          .update({
                            'name': name,
                            'jerseyNumber': number,
                            'position': position,
                            'phone': phone,
                            'email': email,
                          })
                          .then((_) {
                            messenger.showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Cập nhật thông tin cầu thủ thành công!',
                                ),
                                backgroundColor: Colors.green,
                              ),
                            );
                          })
                          .catchError((e) {
                            print("Lỗi sửa cầu thủ: $e");
                            messenger.showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Không thể cập nhật Firestore: $e',
                                ),
                                backgroundColor: Colors.redAccent,
                              ),
                            );
                          });
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: beerColor,
                      foregroundColor: Colors.black,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'CẬP NHẬT CẦU THỦ',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        );
      },
    );
  }

  void _confirmDeletePlayer(Map<String, String> player) {
    final messenger = ScaffoldMessenger.of(context);
    final String? docId = player['id'];
    final String name = player['name'] ?? '';

    showDialog(
      context: context,
      builder: (BuildContext context) {
        final bool isDark = Theme.of(context).brightness == Brightness.dark;
        return AlertDialog(
          backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: Colors.redAccent),
              SizedBox(width: 8),
              Text(
                'Xóa cầu thủ',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          content: Text(
            'Bạn có chắc chắn muốn xóa cầu thủ "$name" khỏi danh sách đội bóng không? Hành động này không thể hoàn tác.',
            style: TextStyle(
              color: isDark ? Colors.white70 : Colors.black87,
              fontSize: 14,
              height: 1.4,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('HỦY', style: TextStyle(color: Colors.grey)),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                FirebaseFirestore.instance
                    .collection('users')
                    .doc(docId)
                    .update({'status': 'deleted'})
                    .then((_) {
                      messenger.showSnackBar(
                        const SnackBar(
                          content: Text('Xóa cầu thủ thành công!'),
                          backgroundColor: Colors.green,
                        ),
                      );
                    })
                    .catchError((e) {
                      print("Lỗi xóa cầu thủ: $e");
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
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: const Text(
                'XÓA',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        );
      },
    );
  }
}
