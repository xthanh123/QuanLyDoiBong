import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:mailer/mailer.dart';
import 'package:mailer/smtp_server.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // 1. Hàm Đăng Ký (Tạo tài khoản + Lưu quyền vào database)
  Future<void> registerUser({
    required String email,
    required String password,
    required String name,
    required String phone,
    required String role, // Chỗ này truyền 'admin' hoặc 'user'
  }) async {
    try {
      // Nhờ Auth tạo tài khoản
      UserCredential userCredential = await _auth
          .createUserWithEmailAndPassword(email: email, password: password);

      String uid = userCredential.user!.uid;

      // Tạo tài khoản xong thì bế cái uid sang Firestore để lưu hồ sơ
      await _firestore.collection('users').doc(uid).set({
        'name': name,
        'email': email,
        'phone': phone,
        'role': role,
        'avatarUrl': 'assets/images/logo.jpg',
        'createdAt':
            FieldValue.serverTimestamp(), // Lưu luôn giờ đăng ký cho xịn
      });

      print("Đăng ký thành công dã man!");
    } catch (e) {
      print("Lỗi đăng ký rồi m ơi: $e");
      rethrow;
    }
  }

  // 1b. Gửi mã OTP SMS đến số điện thoại
  Future<void> verifyPhone({
    required String phoneNumber,
    required Function(String verificationId) onCodeSent,
    required Function(FirebaseAuthException e) onVerificationFailed,
  }) async {
    // Chuyển số điện thoại sang định dạng quốc tế (+84...)
    String formattedPhone = phoneNumber;
    if (phoneNumber.startsWith('0')) {
      formattedPhone = '+84${phoneNumber.substring(1)}';
    } else if (!phoneNumber.startsWith('+')) {
      formattedPhone = '+84$phoneNumber';
    }

    await _auth.verifyPhoneNumber(
      phoneNumber: formattedPhone,
      verificationCompleted: (PhoneAuthCredential credential) async {
        // Tự động xác thực trên thiết bị hỗ trợ
      },
      verificationFailed: (FirebaseAuthException e) {
        onVerificationFailed(e);
      },
      codeSent: (String verificationId, int? resendToken) {
        onCodeSent(verificationId);
      },
      codeAutoRetrievalTimeout: (String verificationId) {},
    );
  }

  // 1c. Đăng ký tài khoản Email và Liên kết Số điện thoại bằng OTP
  Future<void> registerWithPhoneOtp({
    required String email,
    required String password,
    required String name,
    required String phone,
    required String verificationId,
    required String smsCode,
  }) async {
    try {
      // 1. Tạo tài khoản Email/Password trước
      UserCredential userCredential = await _auth
          .createUserWithEmailAndPassword(email: email, password: password);

      // 2. Tạo Phone Credential từ mã OTP
      PhoneAuthCredential phoneCredential = PhoneAuthProvider.credential(
        verificationId: verificationId,
        smsCode: smsCode,
      );

      // 3. Liên kết số điện thoại này vào tài khoản vừa tạo
      await userCredential.user!.linkWithCredential(phoneCredential);

      String uid = userCredential.user!.uid;

      // 4. Lưu hồ sơ vào Firestore
      await _firestore.collection('users').doc(uid).set({
        'name': name,
        'email': email,
        'phone': phone,
        'role': 'user', // Mặc định tài khoản đăng ký là Cầu thủ (user)
        'avatarUrl': 'assets/images/logo.jpg',
        'createdAt': FieldValue.serverTimestamp(),
      });

      print("Đăng ký tài khoản và xác minh SĐT thành công!");
    } catch (e) {
      print("Lỗi trong quá trình xác minh OTP / Đăng ký: $e");
      rethrow;
    }
  }

  // Cấu hình tài khoản gửi Email OTP (SMTP)
  // TODO: Hãy thay thế bằng địa chỉ Gmail và mật khẩu ứng dụng của bạn
  static const String _senderEmail = "fcbeer.app@gmail.com";
  static const String _senderAppPassword =
      "pnwp fclc gouz dyse"; // Mật khẩu ứng dụng 16 ký tự

  // Hàm gửi mã OTP qua Email bằng SMTP
  Future<void> sendEmailOtp({
    required String recipientEmail,
    required String otpCode,
  }) async {
    // Nếu chưa cấu hình email gửi, ném lỗi để hiển thị lên UI cho người dùng biết
    if (_senderEmail.isEmpty ||
        _senderAppPassword.isEmpty ||
        _senderAppPassword == "xxxx xxxx xxxx xxxx") {
      throw Exception(
        "Chưa cấu hình Gmail gửi OTP! Vui lòng mở file lib/auth_service.dart và điền Gmail của bạn + App Password (Mật khẩu ứng dụng) để gửi thư.",
      );
    }

    final smtpServer = gmail(_senderEmail, _senderAppPassword);

    final message = Message()
      ..from = const Address(_senderEmail, 'FC Beer')
      ..recipients.add(recipientEmail)
      ..subject = 'Ma xac minh dang ky - FC Beer'
      ..text = 'Ma OTP dang ky FC Beer cua ban la: $otpCode. Hieu luc trong 5 phut.'
      ..html =
          '''
        <div style="background-color: #121212; padding: 30px; font-family: 'Helvetica Neue', Helvetica, Arial, sans-serif; color: #ffffff; border-radius: 12px; max-width: 500px; margin: 0 auto; border: 1px solid #FFC107;">
          <div style="text-align: center; margin-bottom: 20px;">
            <h1 style="color: #FFC107; font-size: 28px; margin: 0; letter-spacing: 2px;">FC BEER</h1>
            <p style="color: #888; font-style: italic; font-size: 12px; margin-top: 5px;">Đam mê bất tận - Nhậu nhẹt bất bại</p>
          </div>
          <div style="background-color: #1E1E1E; padding: 20px; border-radius: 8px; text-align: center; border: 1px solid #333;">
            <p style="font-size: 16px; margin-top: 0; color: #ddd;">Mã OTP xác minh đăng ký của bạn là:</p>
            <div style="font-size: 36px; font-weight: bold; color: #FFC107; letter-spacing: 6px; margin: 20px 0; padding: 10px; background-color: #121212; border-radius: 6px; display: inline-block; border: 1px dashed #FFC107;">
              $otpCode
            </div>
            <p style="font-size: 13px; color: #888; margin-bottom: 0;">Mã OTP này có hiệu lực trong 5 phút. Vui lòng không chia sẻ mã này cho bất kỳ ai.</p>
          </div>
        </div>
      ''';

    try {
      await send(message, smtpServer);
      print("Đã gửi OTP thành công tới $recipientEmail!");
    } catch (e) {
      print("Lỗi gửi email: $e");
      throw Exception(
        "Gửi email thất bại: $e. Hãy kiểm tra lại cấu hình Gmail gửi hoặc kết nối mạng.",
      );
    }
  }

  // Đăng ký tài khoản sau khi đã xác thực OTP thành công
  Future<void> registerWithEmailOtp({
    required String email,
    required String password,
    required String name,
    required String phone,
  }) async {
    User? user;
    try {
      // 1. Tạo tài khoản Email/Password trực tiếp
      UserCredential userCredential = await _auth
          .createUserWithEmailAndPassword(email: email, password: password);

      user = userCredential.user;
      String uid = user!.uid;

      // 2. Lưu thông tin cầu thủ vào Firestore
      await _firestore.collection('users').doc(uid).set({
        'name': name,
        'email': email,
        'phone': phone,
        'role': 'user', // Mặc định là user (cầu thủ)
        'avatarUrl': 'assets/images/logo.jpg',
        'createdAt': FieldValue.serverTimestamp(),
      });

      print("Đăng ký tài khoản và lưu Firestore thành công!");
    } catch (e) {
      print("Lỗi tạo tài khoản sau OTP: $e");
      // Rollback: Xóa user vừa tạo ở Auth nếu ghi Firestore bị lỗi
      if (user != null) {
        try {
          await user.delete();
          print("Đã rollback: Xóa user ở Firebase Auth thành công.");
        } catch (deleteErr) {
          print("Không thể xóa user rollback: $deleteErr");
        }
      }
      rethrow;
    }
  }

  // 2. Hàm Đăng Nhập & Phân luồng
  Future<void> loginUser(
    BuildContext context,
    String email,
    String password,
  ) async {
    try {
      // Đăng nhập qua Auth
      UserCredential userCredential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      String uid = userCredential.user!.uid;

      // Mò vào Firestore xem thằng này là admin hay user
      DocumentSnapshot userDoc = await _firestore
          .collection('users')
          .doc(uid)
          .get();

      if (userDoc.exists) {
        String role = userDoc.get('role') ?? 'user';

        // Phân luồng: Ai về nhà nấy
        if (role == 'admin') {
          print("Sếp đã vào! Đá sang trang Admin.");
          // Nhớ tạo route '/admin_dashboard' trong MaterialApp nhé
          Navigator.pushReplacementNamed(context, '/admin_dashboard');
        } else {
          print("Cầu thủ vào! Đá sang trang Home.");
          // Nhớ tạo route '/home'
          Navigator.pushReplacementNamed(context, '/home');
        }
      } else {
        print("Ảo thật đấy, không tìm thấy data của user này trên Firestore.");
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Tài khoản chưa được khởi tạo hồ sơ cầu thủ!"),
            backgroundColor: Colors.redAccent,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } on FirebaseAuthException catch (e) {
      print("Toang vụ đăng nhập: $e");
      String message = "Sai Gmail hoặc mật khẩu!";
      if (e.code == 'invalid-email') {
        message = "Địa chỉ email không đúng định dạng!";
      } else if (e.code == 'user-disabled') {
        message = "Tài khoản này đã bị khóa!";
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      print("Toang vụ đăng nhập: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Lỗi đăng nhập: ${e.toString()}"),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }
}
