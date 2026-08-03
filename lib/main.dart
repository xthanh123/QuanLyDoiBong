import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart'; // Import firebase_auth
import 'package:cloud_firestore/cloud_firestore.dart'; // Import firestore
import 'firebase_options.dart';
import 'widgets/main_navigation_wrapper.dart';
import 'login_screen.dart'; // Màn hình đăng nhập mới
import 'auth_gate.dart'; // Cổng xác thực mới

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Chạy ngầm việc tạo Admin để tránh chặn luồng khởi động app (gây treo Logo)
  _createAdminAccountInBackground();

  runApp(const MyApp());
}

Future<void> _createAdminAccountInBackground() async {
  try {
    UserCredential creds = await FirebaseAuth.instance.createUserWithEmailAndPassword(
      email: "fcbeer.app@gmail.com",
      password: "fcbeer.app2015@",
    );
    await FirebaseFirestore.instance.collection('users').doc(creds.user!.uid).set({
      'name': 'Admin FC Beer',
      'email': 'fcbeer.app@gmail.com',
      'phone': '0867743624',
      'role': 'admin',
      'avatarUrl': 'assets/images/logo.jpg',
      'createdAt': FieldValue.serverTimestamp(),
    });
    print("=== TẠO ADMIN THÀNH CÔNG ===");
  } on FirebaseAuthException catch (e) {
    if (e.code == 'email-already-in-use') {
      // Nếu email đã có trên Auth, cập nhật role thành admin trên Firestore
      var query = await FirebaseFirestore.instance
          .collection('users')
          .where('email', isEqualTo: 'fcbeer.app@gmail.com')
          .get();
      if (query.docs.isNotEmpty) {
        await query.docs.first.reference.update({'role': 'admin'});
        print("=== ĐÃ CẬP NHẬT TÀI KHOẢN THÀNH ADMIN ===");
      }
    } else {
      print("=== LỖI TẠO ADMIN: ${e.message} ===");
    }
  } catch (e) {
    print("=== LỖI TẠO ADMIN: $e ===");
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  // Quản lý trạng thái Giao diện Sáng/Tối trên toàn bộ app
  static final ValueNotifier<ThemeMode> themeNotifier = ValueNotifier(ThemeMode.dark);

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: themeNotifier,
      builder: (_, ThemeMode currentMode, __) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'Quản Lý Đội Bóng',
          themeMode: currentMode,
          // Giao diện Sáng (Light Mode)
          theme: ThemeData(
            brightness: Brightness.light,
            primaryColor: const Color(0xFFFFC107),
            scaffoldBackgroundColor: const Color(0xFFF5F5F5), // Nền sáng
            appBarTheme: const AppBarTheme(
              backgroundColor: Colors.transparent,
              elevation: 0,
              iconTheme: IconThemeData(color: Colors.black),
              titleTextStyle: TextStyle(color: Colors.black, fontSize: 20, fontWeight: FontWeight.bold),
            ),
          ),
          // Giao diện Tối (Dark Mode)
          darkTheme: ThemeData(
            brightness: Brightness.dark,
            primaryColor: const Color(0xFFFFC107),
            scaffoldBackgroundColor: const Color(0xFF121212), // Nền tối
            appBarTheme: const AppBarTheme(
              backgroundColor: Colors.transparent,
              elevation: 0,
              iconTheme: IconThemeData(color: Colors.white),
              titleTextStyle: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
            ),
          ),
          home: const AuthGate(),
          routes: {
            '/login': (context) => const LoginScreen(),
            '/admin_dashboard': (context) => const MainNavigationWrapper(), // Cả admin và user đều dùng chung giao diện tab chính
            '/home': (context) => const MainNavigationWrapper(), // Sử dụng wrapper tab chính cho user thường
          },
        );
      },
    );
  }
}

// --- Màn hình fake để test điều hướng Admin ---
class AdminScreen extends StatelessWidget {
  const AdminScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Admin Dashboard'),
      actions: [
        IconButton(
          icon: const Icon(Icons.logout),
          onPressed: () async {
            // Đăng xuất và AuthGate tự động đá về LoginScreen
            await FirebaseAuth.instance.signOut();
          },
        )
      ],
    ), 
    body: const Center(child: Text('Chào sếp lớn! 😎', style: TextStyle(fontSize: 24))),
  );
}
