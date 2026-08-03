import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'login_screen.dart';
import 'widgets/main_navigation_wrapper.dart'; // Để gọi màn MainNavigationWrapper cho User

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    // 1. Check xem có phiên đăng nhập nào đang tồn tại không
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        // App đang tải dữ liệu
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }

        // 2. Đã đăng nhập -> Check tiếp Role
        if (snapshot.hasData) {
          return FutureBuilder<DocumentSnapshot>(
            future: FirebaseFirestore.instance.collection('users').doc(snapshot.data!.uid).get(),
            builder: (context, roleSnapshot) {
              if (roleSnapshot.connectionState == ConnectionState.waiting) {
                return const Scaffold(body: Center(child: CircularProgressIndicator()));
              }

              if (roleSnapshot.hasData && roleSnapshot.data!.exists) {
                // Cả admin và user đều vào chung giao diện chính của app
                return const MainNavigationWrapper();
              }
              
              // Lỡ data trên db bị xóa thì sút ra màn login
              return const LoginScreen();
            },
          );
        }

        // 3. Chưa đăng nhập (hoặc đã đăng xuất) -> Ra màn Login
        return const LoginScreen();
      },
    );
  }
}
