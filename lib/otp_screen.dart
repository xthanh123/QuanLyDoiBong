import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'auth_service.dart';

class OtpScreen extends StatefulWidget {
  final String email;
  final String password;
  final String name;
  final String phone;

  const OtpScreen({
    super.key,
    required this.email,
    required this.password,
    required this.name,
    required this.phone,
  });

  @override
  State<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends State<OtpScreen> {
  final AuthService _authService = AuthService();
  final TextEditingController _otpController = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  
  String? _generatedOtp;
  String _otpCode = "";
  
  // Trạng thái đếm ngược
  Timer? _timer;
  int _countdown = 60;
  bool _canResend = false;
  
  // Trạng thái gửi OTP và xác minh
  bool _isSendingOtp = false;
  bool _isVerifying = false;
  String? _errorMessage;

  static const Color primaryBg = Color(0xFF121212);
  static const Color secondaryBg = Color(0xFF1E1E1E);
  static const Color beerColor = Color(0xFFFFC107);

  @override
  void initState() {
    super.initState();
    _otpController.addListener(_onOtpChanged);
    
    // Tự động sinh và gửi OTP ngay khi mở màn hình
    _generateAndSendOtp();

    // Auto-focus ô nhập OTP sau khi render
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _focusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _otpController.removeListener(_onOtpChanged);
    _otpController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _onOtpChanged() {
    setState(() {
      _otpCode = _otpController.text.trim();
    });
    // Nếu nhập đủ 6 ký tự thì tự động xác nhận
    if (_otpCode.length == 6 && _generatedOtp != null && !_isVerifying) {
      _verifyOtp();
    }
  }

  void _startCountdown() {
    setState(() {
      _countdown = 60;
      _canResend = false;
    });
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_countdown == 0) {
        setState(() {
          _canResend = true;
          _timer?.cancel();
        });
      } else {
        setState(() {
          _countdown--;
        });
      }
    });
  }

  void _showSnackBar(String message, {bool isError = true}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.redAccent : const Color(0xFF4CD964),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // SINH MÃ OTP NGẪU NHIÊN VÀ GỬI QUA EMAIL
  void _generateAndSendOtp() async {
    setState(() {
      _isSendingOtp = true;
      _errorMessage = null;
      _generatedOtp = null;
      _otpController.clear();
      _otpCode = "";
    });

    // 1. Sinh mã OTP 6 số ngẫu nhiên
    final Random random = Random();
    final String newOtp = (100000 + random.nextInt(900000)).toString();

    // 2. Gửi qua SMTP bằng AuthService
    try {
      await _authService.sendEmailOtp(
        recipientEmail: widget.email,
        otpCode: newOtp,
      );

      if (!mounted) return;
      setState(() {
        _generatedOtp = newOtp;
        _isSendingOtp = false;
      });
      _showSnackBar('Đã gửi mã OTP về Gmail!', isError: false);
      _startCountdown();
    } catch (e) {
      if (!mounted) return;
      String errStr = e.toString();
      if (errStr.startsWith('Exception: ')) {
        errStr = errStr.substring(11);
      }
      setState(() {
        _errorMessage = errStr;
        _isSendingOtp = false;
      });
      _showSnackBar('Gửi OTP thất bại. Vui lòng kiểm tra lại.', isError: true);
    }
  }

  // XÁC THỰC OTP & TIẾN HÀNH ĐĂNG KÝ
  Future<void> _verifyOtp() async {
    final String code = _otpController.text.trim();
    if (code.length != 6) {
      _showSnackBar('Vui lòng nhập đủ 6 chữ số!');
      return;
    }

    if (_generatedOtp == null) {
      _showSnackBar('Mã OTP chưa được gửi đi thành công. Hãy bấm gửi lại mã.');
      return;
    }

    // 1. So khớp mã OTP
    if (code != _generatedOtp) {
      _showSnackBar('Mã xác minh không chính xác!');
      return;
    }

    setState(() {
      _isVerifying = true;
    });

    FocusScope.of(context).unfocus();

    // 2. Đúng mã -> Gọi hàm đăng ký tài khoản lưu Firestore
    try {
      await _authService.registerWithEmailOtp(
        email: widget.email,
        password: widget.password,
        name: widget.name,
        phone: widget.phone,
      );

      _showSnackBar('Đăng ký tài khoản thành công!', isError: false);
      
      if (mounted) {
        // Sau khi đăng ký thành công, AuthGate sẽ tự động chuyển sang MainNavigationWrapper
        Navigator.of(context).pop();
      }
    } catch (e) {
      setState(() {
        _isVerifying = false;
      });
      _showSnackBar('Đăng ký tài khoản thất bại: ${e.toString()}');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: primaryBg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SafeArea(
        child: GestureDetector(
          onTap: () => FocusScope.of(context).unfocus(),
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const SizedBox(height: 20),
                // Icon trang trí
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: secondaryBg,
                    shape: BoxShape.circle,
                    border: Border.all(color: beerColor, width: 2),
                    boxShadow: [
                      BoxShadow(
                        color: beerColor.withValues(alpha: 0.1),
                        blurRadius: 20,
                        spreadRadius: 1,
                      )
                    ],
                  ),
                  child: const Icon(
                    Icons.mark_email_read_outlined,
                    color: beerColor,
                    size: 48,
                  ),
                ),
                const SizedBox(height: 32),
                const Text(
                  'Xác thực Gmail',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                RichText(
                  textAlign: TextAlign.center,
                  text: TextSpan(
                    style: const TextStyle(color: Colors.white70, fontSize: 14, height: 1.5),
                    children: [
                      const TextSpan(text: 'Yêu cầu gửi mã OTP xác minh đến địa chỉ\n'),
                      TextSpan(
                        text: widget.email,
                        style: const TextStyle(
                          color: beerColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                    ],
                  ),
                ),

                // Hiển thị Lỗi cấu hình/gửi mail nếu có
                if (_errorMessage != null) ...[
                  const SizedBox(height: 24),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.redAccent.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.redAccent.withValues(alpha: 0.3)),
                    ),
                    child: Column(
                      children: [
                        const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.error_outline, color: Colors.redAccent, size: 20),
                            SizedBox(width: 8),
                            Text(
                              'Lỗi cấu hình gửi mã',
                              style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _errorMessage!,
                          style: const TextStyle(color: Colors.white70, fontSize: 13, height: 1.4),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 40),

                // Trạng thái Đang gửi email
                if (_isSendingOtp) ...[
                  const Center(
                    child: Column(
                      children: [
                        CircularProgressIndicator(color: beerColor),
                        SizedBox(height: 16),
                        Text(
                          'Đang gửi email xác minh...',
                          style: TextStyle(color: Colors.white60, fontSize: 14),
                        ),
                      ],
                    ),
                  ),
                ] 
                // Giao diện nhập mã OTP
                else ...[
                  Stack(
                    children: [
                      // TextField ẩn bên dưới
                      Opacity(
                        opacity: 0,
                        child: SizedBox(
                          height: 55,
                          child: TextField(
                            controller: _otpController,
                            focusNode: _focusNode,
                            keyboardType: TextInputType.number,
                            maxLength: 6,
                            enabled: _generatedOtp != null,
                            decoration: const InputDecoration(
                              counterText: "",
                            ),
                            style: const TextStyle(fontSize: 1),
                          ),
                        ),
                      ),
                      // Hiển thị 6 ô mã OTP
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: List.generate(6, (index) {
                          String char = "";
                          if (_otpCode.length > index) {
                            char = _otpCode[index];
                          }
                          bool isFocused = _otpCode.length == index && _focusNode.hasFocus;
                          bool isDisabled = _generatedOtp == null;
                          return AnimatedContainer(
                            duration: const Duration(milliseconds: 150),
                            width: 46,
                            height: 56,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: isDisabled ? Colors.grey[900]!.withValues(alpha: 0.5) : secondaryBg,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: isFocused 
                                    ? beerColor 
                                    : (isDisabled ? Colors.grey[900]! : Colors.grey[800]!),
                                width: isFocused ? 2 : 1,
                              ),
                              boxShadow: isFocused ? [
                                BoxShadow(
                                  color: beerColor.withValues(alpha: 0.3),
                                  blurRadius: 10,
                                  spreadRadius: 1,
                                )
                              ] : [],
                            ),
                            child: Text(
                              char,
                              style: TextStyle(
                                color: isDisabled ? Colors.white30 : Colors.white,
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          );
                        }),
                      ),
                    ],
                  ),
                  const SizedBox(height: 40),

                  // Đếm ngược hoặc gửi lại
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text(
                        'Không nhận được email? ',
                        style: TextStyle(color: Colors.white60, fontSize: 14),
                      ),
                      _canResend || _generatedOtp == null
                          ? GestureDetector(
                              onTap: _isVerifying ? null : _generateAndSendOtp,
                              child: const Text(
                                'Gửi lại mã',
                                style: TextStyle(
                                  color: beerColor,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                  decoration: TextDecoration.underline,
                                ),
                              ),
                            )
                          : Text(
                              'Gửi lại sau (${_countdown}s)',
                              style: const TextStyle(
                                color: Colors.white30,
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                    ],
                  ),
                ],

                const SizedBox(height: 48),

                // Nút Xác nhận
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: (_isVerifying || _generatedOtp == null || _isSendingOtp) 
                        ? null 
                        : _verifyOtp,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: beerColor,
                      foregroundColor: Colors.black,
                      disabledBackgroundColor: beerColor.withValues(alpha: 0.4),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      elevation: 4,
                      shadowColor: beerColor.withValues(alpha: 0.3),
                    ),
                    child: _isVerifying
                        ? const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                              color: Colors.black,
                              strokeWidth: 2.5,
                            ),
                          )
                        : const Text(
                            'XÁC NHẬN ĐĂNG KÝ',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1.2,
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
