import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import '../main.dart'; // Import main.dart để thay đổi themeNotifier

class MenuScreen extends StatefulWidget {
  const MenuScreen({super.key});

  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Dữ liệu cá nhân mặc định
  String _name = 'Cầu thủ FC Beer';
  String _email = 'fcbeer.member@gmail.com';
  String _phone = 'Chưa thiết lập';
  String _role = 'user';
  String _jerseyNumber = '10';
  String _position = 'Tiền đạo';
  String? _avatarUrl;
  String? _localAvatarPath;

  bool _isLoading = true;
  bool _notificationsEnabled = true;

  static const Color secondaryBgDark = Color(0xFF1E1E1E);
  static const Color beerColor = Color(0xFFFFC107);
  static const Color greenColor = Color(0xFF4CD964);
  static const Color redColor = Color(0xFFFF3B30);

  @override
  void initState() {
    super.initState();
    _loadUserProfile();
  }

  // TẢI HỒ SƠ TỪ FIRESTORE
  Future<void> _loadUserProfile() async {
    try {
      final User? user = _auth.currentUser;
      if (user != null) {
        setState(() {
          _email = user.email ?? _email;
        });

        final DocumentSnapshot userDoc =
            await _firestore.collection('users').doc(user.uid).get();

        if (userDoc.exists && mounted) {
          final data = userDoc.data() as Map<String, dynamic>;
          final String loadedRole = data['role'] ?? _role;
          String? loadedAvatar = data['avatarUrl'] ?? data['image'];

          if (loadedRole == 'admin' && (loadedAvatar == null || loadedAvatar.isEmpty)) {
            loadedAvatar = 'assets/images/logo.jpg';
            _firestore.collection('users').doc(user.uid).update({'avatarUrl': loadedAvatar}).catchError((e) {
              debugPrint("Lỗi cập nhật ảnh nền Admin: $e");
            });
          }

          setState(() {
            _name = data['name'] ?? _name;
            _phone = data['phone'] ?? _phone;
            _role = loadedRole;
            _jerseyNumber = data['jerseyNumber']?.toString() ?? _jerseyNumber;
            _position = data['position'] ?? _position;
            _avatarUrl = loadedAvatar;
            _isLoading = false;
          });
          return;
        }
      }
    } catch (e) {
      debugPrint("Lỗi tải hồ sơ cá nhân: $e");
    }
    if (mounted) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  // CHỈNH SỬA HỒ SƠ QUA BOTTOM SHEET
  void _showEditProfileBottomSheet() {
    final TextEditingController nameController = TextEditingController(text: _name);
    final TextEditingController phoneController = TextEditingController(text: _phone);
    final TextEditingController jerseyController = TextEditingController(text: _jerseyNumber);
    String selectedPosition = _position;

    final List<String> positions = ['Thủ môn', 'Hậu vệ', 'Tiền vệ', 'Tiền đạo'];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).brightness == Brightness.dark ? secondaryBgDark : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (BuildContext context) {
        final bool isDark = Theme.of(context).brightness == Brightness.dark;
        final Color textCol = isDark ? Colors.white : Colors.black87;
        final Color fieldBg = isDark ? const Color(0xFF121212) : const Color(0xFFF0F0F0);

        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom + 20,
                left: 20,
                right: 20,
                top: 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Chỉnh Sửa Hồ Sơ Cầu Thủ',
                          style: TextStyle(
                            color: textCol,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        IconButton(
                          icon: Icon(Icons.close, color: isDark ? Colors.white60 : Colors.black54),
                          onPressed: () => Navigator.pop(context),
                        ),
                      ],
                    ),
                    const Divider(color: Colors.white24),
                    const SizedBox(height: 12),

                    // Họ và tên
                    TextField(
                      controller: nameController,
                      style: TextStyle(color: textCol),
                      decoration: InputDecoration(
                        labelText: 'Họ và tên cầu thủ',
                        labelStyle: TextStyle(color: isDark ? Colors.white60 : Colors.black54),
                        prefixIcon: const Icon(Icons.person, color: beerColor),
                        filled: true,
                        fillColor: fieldBg,
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: isDark ? Colors.grey[800]! : Colors.grey[300]!),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: beerColor),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Số điện thoại
                    TextField(
                      controller: phoneController,
                      keyboardType: TextInputType.phone,
                      style: TextStyle(color: textCol),
                      decoration: InputDecoration(
                        labelText: 'Số điện thoại',
                        labelStyle: TextStyle(color: isDark ? Colors.white60 : Colors.black54),
                        prefixIcon: const Icon(Icons.phone, color: beerColor),
                        filled: true,
                        fillColor: fieldBg,
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: isDark ? Colors.grey[800]! : Colors.grey[300]!),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: beerColor),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Số áo thi đấu
                    TextField(
                      controller: jerseyController,
                      keyboardType: TextInputType.number,
                      style: TextStyle(color: textCol),
                      decoration: InputDecoration(
                        labelText: 'Số áo thi đấu',
                        labelStyle: TextStyle(color: isDark ? Colors.white60 : Colors.black54),
                        prefixIcon: const Icon(Icons.tag, color: beerColor),
                        filled: true,
                        fillColor: fieldBg,
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: isDark ? Colors.grey[800]! : Colors.grey[300]!),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: beerColor),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Vị trí thi đấu
                    Text(
                      'Vị trí sở trường:',
                      style: TextStyle(color: isDark ? Colors.white70 : Colors.black87, fontSize: 13),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: positions.map((pos) {
                        final bool isSelected = selectedPosition == pos;
                        return ChoiceChip(
                          label: Text(pos),
                          selected: isSelected,
                          selectedColor: beerColor.withValues(alpha: 0.2),
                          checkmarkColor: beerColor,
                          labelStyle: TextStyle(
                            color: isSelected ? beerColor : (isDark ? Colors.grey : Colors.black87),
                            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                          ),
                          onSelected: (val) {
                            if (val) {
                              setModalState(() {
                                selectedPosition = pos;
                              });
                            }
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 24),

                    // Nút xác nhận lưu
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        onPressed: () async {
                          final String newName = nameController.text.trim();
                          final String newPhone = phoneController.text.trim();
                          final String newJersey = jerseyController.text.trim();
                          final messenger = ScaffoldMessenger.of(context);

                          if (newName.isEmpty || newPhone.isEmpty || newJersey.isEmpty) {
                            messenger.showSnackBar(
                              const SnackBar(content: Text('Vui lòng nhập đầy đủ thông tin!')),
                            );
                            return;
                          }

                          Navigator.pop(context);

                          setState(() {
                            _name = newName;
                            _phone = newPhone;
                            _jerseyNumber = newJersey;
                            _position = selectedPosition;
                          });

                          try {
                            final User? user = _auth.currentUser;
                            if (user != null) {
                              await _firestore.collection('users').doc(user.uid).update({
                                'name': newName,
                                'phone': newPhone,
                                'jerseyNumber': newJersey,
                                'position': selectedPosition,
                              });
                              messenger.showSnackBar(
                                const SnackBar(
                                  content: Text('Cập nhật hồ sơ thành công!'),
                                  backgroundColor: Color(0xFF4CD964),
                                ),
                              );
                            }
                          } catch (e) {
                            debugPrint("Lỗi lưu lên Firestore: $e");
                            messenger.showSnackBar(
                              const SnackBar(
                                  content: Text('Hồ sơ cập nhật cục bộ thành công!'),
                                  backgroundColor: beerColor,
                                ),
                            );
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: beerColor,
                          foregroundColor: Colors.black,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        child: const Text('LƯU THÔNG TIN', style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  // DIALOG XÁC NHẬN ĐĂNG XUẤT
  void _confirmLogout() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        final bool isDark = Theme.of(context).brightness == Brightness.dark;
        return AlertDialog(
          backgroundColor: isDark ? secondaryBgDark : Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Row(
            children: [
              Icon(Icons.logout, color: redColor),
              SizedBox(width: 8),
              Text('Đăng xuất', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ],
          ),
          content: Text(
            'Bạn có chắc chắn muốn đăng xuất tài khoản khỏi hệ thống quản lý?',
            style: TextStyle(color: isDark ? Colors.white70 : Colors.black87, fontSize: 14, height: 1.4),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('HỦY', style: TextStyle(color: Colors.grey)),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.pop(context);
                await _auth.signOut();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: redColor,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              child: const Text('ĐỒNG Ý', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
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
        debugPrint("Error decoding base64 avatar: $e");
        return AssetImage(fallbackAsset);
      }
    }
    if (cleanedUrl.startsWith('http')) {
      return NetworkImage(cleanedUrl);
    }
    return AssetImage(cleanedUrl);
  }

  @override
  Widget build(BuildContext context) {
    final bool isAdmin = _role == 'admin';

    // Cấu hình màu sắc động thích ứng với Chế độ sáng và tối
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color currentSecondaryBg = isDark ? secondaryBgDark : Colors.white;
    final Color currentTextColor = isDark ? Colors.white : Colors.black;
    final Color currentSubtitleColor = isDark ? Colors.white70 : const Color(0xFF454545);
    final Color currentBorderColor = isDark ? Colors.white12 : Colors.black12;
    final Color trailingArrowColor = isDark ? Colors.white30 : Colors.black54;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text(
          'Hồ Sơ Cầu Thủ',
          style: TextStyle(color: beerColor, fontWeight: FontWeight.bold, letterSpacing: 1.2),
        ),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: beerColor))
          : SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Column(
                children: [
                  const SizedBox(height: 20),

                  // 1. Thẻ thông tin cá nhân Header
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 16),
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: currentSecondaryBg,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: currentBorderColor),
                      boxShadow: isDark
                          ? []
                          : [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.05),
                                blurRadius: 10,
                                spreadRadius: 1,
                              )
                            ],
                    ),
                    child: Column(
                      children: [
                        // Avatar cầu thủ
                        GestureDetector(
                          onTap: _pickAndUploadAvatar,
                          child: Stack(
                            alignment: Alignment.bottomRight,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(4),
                                decoration: const BoxDecoration(
                                  color: beerColor,
                                  shape: BoxShape.circle,
                                ),
                                child: CircleAvatar(
                                  radius: 46,
                                  backgroundColor: isDark ? const Color(0xFF121212) : Colors.grey[100],
                                  backgroundImage: _localAvatarPath != null
                                      ? FileImage(File(_localAvatarPath!))
                                      : (_avatarUrl != null && _avatarUrl!.isNotEmpty
                                          ? _getAvatarProvider(_avatarUrl, 'assets/images/hauve.jpg')
                                          : null),
                                  child: (_localAvatarPath != null || (_avatarUrl != null && _avatarUrl!.isNotEmpty))
                                      ? null
                                      : Text(
                                          _jerseyNumber,
                                          style: const TextStyle(
                                            color: beerColor,
                                            fontSize: 36,
                                            fontWeight: FontWeight.w900,
                                          ),
                                        ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.all(6),
                                decoration: const BoxDecoration(
                                  color: beerColor,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.camera_alt,
                                  size: 16,
                                  color: Colors.black,
                                ),
                              )
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Tên cầu thủ
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              _name,
                              style: TextStyle(
                                color: currentTextColor,
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            if (isAdmin) ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: beerColor.withValues(alpha: 0.2),
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(color: beerColor, width: 0.5),
                                ),
                                child: const Row(
                                  children: [
                                    Icon(Icons.shield, color: beerColor, size: 12),
                                    SizedBox(width: 2),
                                    Text('ADMIN', style: TextStyle(color: beerColor, fontSize: 8, fontWeight: FontWeight.bold)),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 6),

                        // Email & SĐT
                        Text(
                          _email,
                          style: TextStyle(color: isDark ? Colors.white38 : Colors.black38, fontSize: 13),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'SĐT: $_phone',
                          style: TextStyle(color: currentSubtitleColor, fontSize: 13),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Vị trí: $_position',
                          style: const TextStyle(color: beerColor, fontSize: 13, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // 2. Thống kê phong độ cầu thủ (Stats Card) - Lấy số liệu thật từ Firestore
                  StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance.collection('matches').snapshots(),
                    builder: (context, snapshot) {
                      int totalMatches = 0;
                      int totalGoals = 0;
                      int totalConceded = 0;

                      if (snapshot.hasData && snapshot.data != null) {
                        for (var doc in snapshot.data!.docs) {
                          final data = doc.data() as Map<String, dynamic>;
                          final String status = data['status'] ?? 'upcoming';
                          if (status == 'finished') {
                            totalMatches++;
                            totalGoals += (data['homeScore'] as num? ?? 0).toInt();
                            totalConceded += (data['awayScore'] as num? ?? 0).toInt();
                          }
                        }
                      }

                      return Container(
                        margin: const EdgeInsets.symmetric(horizontal: 16),
                        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
                        decoration: BoxDecoration(
                          color: currentSecondaryBg,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: currentBorderColor),
                          boxShadow: isDark
                              ? []
                              : [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.05),
                                    blurRadius: 10,
                                    spreadRadius: 1,
                                  )
                                ],
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            _buildStatItem('Số Trận', totalMatches.toString(), Icons.directions_run, beerColor, currentTextColor),
                            _buildStatDivider(),
                            _buildStatItem('Bàn Thắng', totalGoals.toString(), Icons.sports_score, greenColor, currentTextColor),
                            _buildStatDivider(),
                            _buildStatItem('Bàn Thua', totalConceded.toString(), Icons.sports_soccer, Colors.blueAccent, currentTextColor),
                          ],
                        ),
                      );
                    },
                  ),

                  const SizedBox(height: 24),

                  // 3. Cài đặt & Chức năng
                  const Padding(
                    padding: EdgeInsets.only(left: 20.0, bottom: 8.0),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'CÀI ĐẶT & CHỨC NĂNG',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.2,
                        ),
                      ),
                    ),
                  ),

                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      color: currentSecondaryBg,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: currentBorderColor),
                      boxShadow: isDark
                          ? []
                          : [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.05),
                                blurRadius: 10,
                                spreadRadius: 1,
                              )
                            ],
                    ),
                    child: Column(
                      children: [
                        // Chỉnh sửa hồ sơ
                        ListTile(
                          leading: const Icon(Icons.edit, color: beerColor),
                          title: Text('Chỉnh sửa thông tin cá nhân', style: TextStyle(color: currentTextColor, fontSize: 14)),
                          trailing: Icon(Icons.arrow_forward_ios, color: trailingArrowColor, size: 14),
                          onTap: _showEditProfileBottomSheet,
                        ),
                        const Divider(color: Colors.white10, height: 1),

                        // Switch Bật/Tắt chế độ Tối (Dark Mode)
                        SwitchListTile(
                          secondary: Icon(
                            isDark ? Icons.dark_mode : Icons.light_mode,
                            color: beerColor,
                          ),
                          title: Text('Giao diện tối (Dark Mode)', style: TextStyle(color: currentTextColor, fontSize: 14)),
                          activeColor: beerColor,
                          value: isDark,
                          onChanged: (bool val) {
                            setState(() {
                              MyApp.themeNotifier.value = val ? ThemeMode.dark : ThemeMode.light;
                            });
                          },
                        ),
                        const Divider(color: Colors.white10, height: 1),

                        // Bật tắt thông báo
                        SwitchListTile(
                          secondary: const Icon(Icons.notifications_none, color: beerColor),
                          title: Text('Thông báo trận đấu', style: TextStyle(color: currentTextColor, fontSize: 14)),
                          activeColor: beerColor,
                          value: _notificationsEnabled,
                          onChanged: (bool val) {
                            setState(() {
                              _notificationsEnabled = val;
                            });
                          },
                        ),
                        const Divider(color: Colors.white10, height: 1),

                        // Trợ giúp
                        ListTile(
                          leading: const Icon(Icons.help_outline, color: beerColor),
                          title: Text('Trợ giúp & Hướng dẫn', style: TextStyle(color: currentTextColor, fontSize: 14)),
                          trailing: Icon(Icons.arrow_forward_ios, color: trailingArrowColor, size: 14),
                          onTap: () {
                            showDialog(
                              context: context,
                              builder: (context) => AlertDialog(
                                backgroundColor: isDark ? secondaryBgDark : Colors.white,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                title: const Text('Hướng dẫn sử dụng'),
                                content: Text(
                                  'Chào mừng bạn đến với App Quản Lý Đội Bóng FC Beer! \n\n'
                                  '- Cầu thủ có thể xem lịch đấu, đăng ký tham gia trận đấu, xem số dư quỹ đội.\n'
                                  '- Ban quản trị có quyền cập nhật lịch đấu, thêm thu chi quỹ đội.',
                                  style: TextStyle(color: currentSubtitleColor, fontSize: 14, height: 1.4),
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(context),
                                    child: const Text('ĐÃ HIỂU', style: TextStyle(color: beerColor)),
                                  )
                                ],
                              ),
                            );
                          },
                        ),
                        if (isAdmin) ...[
                          const Divider(color: Colors.white10, height: 1),
                          ListTile(
                            leading: const Icon(Icons.visibility_off, color: beerColor),
                            title: Text('Tài khoản bị ẩn', style: TextStyle(color: currentTextColor, fontSize: 14)),
                            trailing: Icon(Icons.arrow_forward_ios, color: trailingArrowColor, size: 14),
                            onTap: _showHiddenUsersBottomSheet,
                          ),
                        ],
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Nút Đăng xuất
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      color: currentSecondaryBg,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: currentBorderColor),
                      boxShadow: isDark
                          ? []
                          : [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.05),
                                blurRadius: 10,
                                spreadRadius: 1,
                              )
                            ],
                    ),
                    child: ListTile(
                      leading: const Icon(Icons.logout, color: redColor),
                      title: const Text('Đăng xuất tài khoản', style: TextStyle(color: redColor, fontSize: 14, fontWeight: FontWeight.bold)),
                      trailing: const Icon(Icons.arrow_forward_ios, color: redColor, size: 14),
                      onTap: _confirmLogout,
                    ),
                  ),

                  const SizedBox(height: 40),
                  Text(
                    'FC Beer Manager v1.0.0',
                    style: TextStyle(color: isDark ? Colors.white24 : Colors.black26, fontSize: 11),
                  ),
                  const SizedBox(height: 30),
                ],
              ),
            ),
    );
  }

  // TIỂU TIẾT HIỂN THỊ CHỈ SỐ BÓNG ĐÁ
  Widget _buildStatItem(String label, String value, IconData icon, Color color, Color textCol) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      children: [
        Icon(icon, color: color, size: 22),
        const SizedBox(height: 6),
        Text(
          value,
          style: TextStyle(color: textCol, fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(color: isDark ? Colors.white38 : const Color(0xFF666666), fontSize: 10),
        ),
      ],
    );
  }

  Widget _buildStatDivider() {
    return Container(
      height: 30,
      width: 1,
      color: Colors.white12,
    );
  }

  Future<void> _pickAndUploadAvatar() async {
    final ImagePicker picker = ImagePicker();
    final messenger = ScaffoldMessenger.of(context);
    
    try {
      final XFile? pickedFile = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 256,
        maxHeight: 256,
        imageQuality: 60,
      );
      
      if (pickedFile == null) return;
      
      // Update local preview immediately for snappy UX
      setState(() {
        _localAvatarPath = pickedFile.path;
      });
      
      final File file = File(pickedFile.path);
      final User? user = _auth.currentUser;
      if (user == null) return;
      
      messenger.showSnackBar(
        const SnackBar(content: Text('Đang lưu ảnh đại diện...')),
      );
      
      // Encode image bytes to Base64 Data URL
      final bytes = await file.readAsBytes();
      final base64Image = base64Encode(bytes);
      final dataUrl = 'data:image/jpeg;base64,$base64Image';
      
      // Update Firestore
      await _firestore.collection('users').doc(user.uid).update({
        'avatarUrl': dataUrl,
      });
      
      if (mounted) {
        setState(() {
          _avatarUrl = dataUrl;
        });
        messenger.showSnackBar(
          const SnackBar(
            content: Text('Đổi ảnh đại diện thành công!'),
            backgroundColor: greenColor,
          ),
        );
      }
    } catch (e) {
      debugPrint("Lỗi tải ảnh đại diện: $e");
      messenger.showSnackBar(
        SnackBar(
          content: Text('Lỗi đổi ảnh đại diện: $e'),
          backgroundColor: redColor,
        ),
      );
    }
  }

  // HIỂN THỊ DANH SÁCH TÀI KHOẢN BỊ ẨN
  void _showHiddenUsersBottomSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).brightness == Brightness.dark ? secondaryBgDark : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (BuildContext context) {
        final bool isDark = Theme.of(context).brightness == Brightness.dark;
        final Color textCol = isDark ? Colors.white : Colors.black87;
        final Color subtitleCol = isDark ? Colors.white70 : const Color(0xFF454545);

        return DraggableScrollableSheet(
          initialChildSize: 0.6,
          minChildSize: 0.4,
          maxChildSize: 0.9,
          expand: false,
          builder: (context, scrollController) {
            return Column(
              children: [
                const SizedBox(height: 12),
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: isDark ? Colors.white24 : Colors.black12,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 16),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Danh Sách Tài Khoản Bị Ẩn',
                        style: TextStyle(
                          color: textCol,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      IconButton(
                        icon: Icon(Icons.close, color: isDark ? Colors.white60 : Colors.black54),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                ),
                const Divider(color: Colors.white24, height: 1),
                Expanded(
                  child: StreamBuilder<QuerySnapshot>(
                    stream: _firestore
                        .collection('users')
                        .where('status', isEqualTo: 'deleted')
                        .snapshots(),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator(color: beerColor));
                      }
                      if (snapshot.hasError) {
                        return Center(child: Text('Đã xảy ra lỗi!', style: TextStyle(color: textCol)));
                      }
                      final docs = snapshot.data?.docs ?? [];
                      if (docs.isEmpty) {
                        return Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.visibility_off_outlined, size: 64, color: isDark ? Colors.white38 : Colors.black38),
                              const SizedBox(height: 16),
                              Text(
                                'Không có tài khoản nào bị ẩn',
                                style: TextStyle(color: isDark ? Colors.white60 : Colors.black54, fontSize: 14),
                              ),
                            ],
                          ),
                        );
                      }
                      return ListView.separated(
                        controller: scrollController,
                        padding: const EdgeInsets.all(20),
                        itemCount: docs.length,
                        separatorBuilder: (context, index) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final doc = docs[index];
                          final data = doc.data() as Map<String, dynamic>;
                          final String name = data['name'] ?? 'Cầu thủ';
                          final String position = data['position'] ?? 'Chưa rõ vị trí';
                          final String jerseyNumber = data['jerseyNumber']?.toString() ?? '';
                          final String? avatarUrl = data['avatarUrl'] ?? data['image'];

                          final imgProvider = _getAvatarProvider(avatarUrl, 'assets/images/hauve.jpg');

                          return Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: isDark ? const Color(0xFF2E2E2E) : const Color(0xFFF9F9F9),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: isDark ? Colors.white10 : Colors.black12,
                                width: 1,
                              ),
                            ),
                            child: ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: Container(
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: beerColor, width: 1.5),
                                  image: DecorationImage(image: imgProvider, fit: BoxFit.cover),
                                ),
                              ),
                              title: Row(
                                children: [
                                  if (jerseyNumber.isNotEmpty) ...[
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                                      decoration: BoxDecoration(
                                        color: beerColor.withValues(alpha: 0.2),
                                        borderRadius: BorderRadius.circular(4),
                                        border: Border.all(color: beerColor, width: 0.5),
                                      ),
                                      child: Text(
                                        '#$jerseyNumber',
                                        style: const TextStyle(
                                          color: beerColor,
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                  ],
                                  Expanded(
                                    child: Text(
                                      name,
                                      style: TextStyle(
                                        color: textCol,
                                        fontSize: 15,
                                        fontWeight: FontWeight.bold,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                              subtitle: Text(
                                position,
                                style: TextStyle(color: subtitleCol, fontSize: 12),
                              ),
                              trailing: IconButton(
                                icon: const Icon(Icons.settings_backup_restore, color: beerColor),
                                onPressed: () => _confirmRestoreUser(doc.id, name),
                              ),
                              onTap: () => _confirmRestoreUser(doc.id, name),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // XÁC NHẬN KHÔI PHỤC TÀI KHOẢN
  void _confirmRestoreUser(String userId, String name) {
    final messenger = ScaffoldMessenger.of(context);
    showDialog(
      context: context,
      builder: (BuildContext context) {
        final bool isDark = Theme.of(context).brightness == Brightness.dark;
        return AlertDialog(
          backgroundColor: isDark ? secondaryBgDark : Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Row(
            children: [
              Icon(Icons.restore, color: beerColor),
              SizedBox(width: 8),
              Text('Khôi phục tài khoản', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ],
          ),
          content: Text(
            'Bạn có chắc chắn muốn khôi phục và hiển thị lại tài khoản "$name" không?',
            style: TextStyle(color: isDark ? Colors.white70 : Colors.black87, fontSize: 14, height: 1.4),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('HỦY', style: TextStyle(color: Colors.grey)),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.pop(context);
                try {
                  await _firestore.collection('users').doc(userId).update({'status': 'active'});
                  messenger.showSnackBar(
                    SnackBar(
                      content: Text('Đã khôi phục tài khoản "$name" thành công!'),
                      backgroundColor: greenColor,
                    ),
                  );
                } catch (e) {
                  messenger.showSnackBar(
                    SnackBar(
                      content: Text('Lỗi khôi phục tài khoản: $e'),
                      backgroundColor: redColor,
                    ),
                  );
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: beerColor,
                foregroundColor: Colors.black,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              child: const Text('ĐỒNG Ý', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );
  }
}
