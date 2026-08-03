import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart'; // Import firebase_auth
import 'package:cloud_firestore/cloud_firestore.dart'; // Import cloud_firestore
import 'dart:async';
import 'dart:convert';

class LiveHeader extends StatefulWidget {
  const LiveHeader({super.key});

  @override
  State<LiveHeader> createState() => _LiveHeaderState();
}

class _LiveHeaderState extends State<LiveHeader> {
  late Timer _timer;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    // Cài báo thức cứ đúng 1 phút thì giật hàm setState để vẽ lại mỗi cái đồng hồ
    _timer = Timer.periodic(const Duration(minutes: 1), (timer) {
      setState(() {
        _now = DateTime.now();
      });
    });
  }

  @override
  void dispose() {
    _timer.cancel(); // Nhớ tắt timer khi bỏ app để khỏi tràn RAM
    super.dispose();
  }

  String _getFormattedDate() {
    const weekdays = ['', 'Thứ Hai', 'Thứ Ba', 'Thứ Tư', 'Thứ Năm', 'Thứ Sáu', 'Thứ Bảy', 'Chủ Nhật'];
    String dayOfWeek = weekdays[_now.weekday];
    
    String hour = _now.hour.toString().padLeft(2, '0');
    String minute = _now.minute.toString().padLeft(2, '0');
    
    return '$dayOfWeek, ${_now.day} Tháng ${_now.month} • $hour:$minute';
  }

  ImageProvider _getAvatarProvider(String? avatarUrl, String fallbackUrl) {
    if (avatarUrl == null || avatarUrl.trim().isEmpty) {
      return NetworkImage(fallbackUrl);
    }
    final String cleanedUrl = avatarUrl.trim();
    if (cleanedUrl.startsWith('data:image/')) {
      try {
        final base64Str = cleanedUrl.split(',').last;
        return MemoryImage(base64Decode(base64Str));
      } catch (e) {
        print("Error decoding base64 avatar: $e");
        return NetworkImage(fallbackUrl);
      }
    }
    if (cleanedUrl.startsWith('http')) {
      return NetworkImage(cleanedUrl);
    }
    return AssetImage(cleanedUrl);
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color textColor = isDark ? Colors.white : Colors.black;
    final Color subtitleColor = isDark ? Colors.white70 : const Color(0xFF555555);
    final Color iconColor = isDark ? Colors.white : Colors.black87;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        StreamBuilder<DocumentSnapshot>(
          stream: FirebaseFirestore.instance.collection('users').doc(FirebaseAuth.instance.currentUser?.uid).snapshots(),
          builder: (context, snapshot) {
            String name = 'Cầu Thủ';
            String? avatarUrl;
            if (snapshot.hasData && snapshot.data!.exists) {
              final data = snapshot.data!.data() as Map<String, dynamic>?;
              if (data != null) {
                name = data['name'] ?? name;
                avatarUrl = data['avatarUrl'] ?? data['image'];
              }
            } else {
              final user = FirebaseAuth.instance.currentUser;
              name = user?.displayName ?? user?.email?.split('@')[0] ?? name;
            }

            return Row(
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundImage: _getAvatarProvider(
                    avatarUrl,
                    'https://i.pravatar.cc/150?u=hlvan',
                  ),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Xin Chào HLV $name',
                      style: TextStyle(color: textColor, fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    Text(_getFormattedDate(), style: TextStyle(color: subtitleColor, fontSize: 14)), 
                  ],
                ),
              ],
            );
          },
        ),
        Row(
          children: [
            IconButton(
              icon: Icon(Icons.logout, color: iconColor.withValues(alpha: 0.8), size: 24),
              onPressed: () async {
                await FirebaseAuth.instance.signOut();
              },
            ),
            const SizedBox(width: 8),
            Stack(
              children: [
                Icon(Icons.notifications_none, color: iconColor, size: 28),
                Positioned(
                  right: 0,
                  top: 0,
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: const BoxDecoration(
                      color: Colors.red,
                      shape: BoxShape.circle,
                    ),
                    child: const Text(
                      '1',
                      style: TextStyle(color: Colors.white, fontSize: 10),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}