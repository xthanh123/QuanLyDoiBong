import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/services.dart';
import 'dart:async';

class FundScreen extends StatefulWidget {
  const FundScreen({super.key});

  @override
  State<FundScreen> createState() => _FundScreenState();
}

class _Contributor {
  final String name;
  final int amount;
  final String
  type; // 'student' (sinh viên), 'working' (đi làm), 'other' (khác)

  _Contributor({required this.name, required this.amount, required this.type});

  Map<String, dynamic> toJson() => {
    'name': name,
    'amount': amount,
    'type': type,
  };

  factory _Contributor.fromJson(Map<String, dynamic> json) => _Contributor(
    name: json['name'] ?? '',
    amount: json['amount'] ?? 0,
    type: json['type'] ?? 'working',
  );
}

class _OtpTransaction {
  final String title;
  final int amount;
  final String type; // 'income' hoặc 'expense'
  final String category; // 'pitch', 'water', 'sponsor', 'monthly', 'other'
  final DateTime date;
  final List<_Contributor> paidMembers;

  _OtpTransaction({
    required this.title,
    required this.amount,
    required this.type,
    required this.category,
    required this.date,
    this.paidMembers = const [],
  });
}

class _FundScreenState extends State<FundScreen> {
  String _userRole = 'admin'; // Mặc định là admin để test giao diện đầy đủ
  bool _isLoadingRole = true;

  // Sử dụng dữ liệu cục bộ (Local State) trước để đảm bảo UI chạy mượt không bị lỗi phân quyền Firebase
  final List<_OtpTransaction> _transactions = [];

  static const Color beerColor = Color(0xFFFFC107);
  static const Color greenColor = Color(0xFF4CD964);
  static const Color redColor = Color(0xFFFF3B30);

  bool get isDark => Theme.of(context).brightness == Brightness.dark;
  Color get primaryBg =>
      isDark ? const Color(0xFF121212) : const Color(0xFFF5F5F5);
  Color get secondaryBg => isDark ? const Color(0xFF1E1E1E) : Colors.white;
  Color get textColor => isDark ? Colors.white : Colors.black;
  Color get subtitleColor => isDark ? Colors.white70 : const Color(0xFF454545);
  Color get borderColor =>
      isDark ? const Color(0xFF303030) : const Color(0xFFE0E0E0);

  bool _isUsingFirestore = false;

  StreamSubscription<QuerySnapshot>? _usersSubscription;
  StreamSubscription<QuerySnapshot>? _transactionsSubscription;

  // Cấu hình danh sách tên thành viên
  static const List<String> _fallbackPlayerNames = [
    'Nguyễn Đức Viễn',
    'Huynguyen',
    'Dương Hoàng Anh',
    'Lợi Mssi',
    'Hoàng Trà',
    'Hữu Giang',
    'Hunglee',
    'Hùng Anh',
  ];

  List<String> _memberNames = [];
  Map<String, String> _memberStatuses = {};

  // Trạng thái bộ lọc và Tab
  int? _filterMonth = DateTime.now().month; // null nghĩa là "Tất cả"
  int _filterYear = DateTime.now().year;
  String _activeTab =
      'history'; // 'history' (Lịch sử) hoặc 'table' (Bảng đóng quỹ) hoặc 'eating' (Chia tiền ăn)

  // Trạng thái cho chức năng chia tiền ăn uống
  final TextEditingController _eatingAmountController = TextEditingController();
  final Set<String> _selectedEatingMembers = {};
  bool _initializedEatingMembers = false;
  bool _showEatingQR = false;

  @override
  void dispose() {
    _usersSubscription?.cancel();
    _transactionsSubscription?.cancel();
    _eatingAmountController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _checkUserRole();
    _listenToMemberNames();
    _listenToFirestoreTransactions();
  }

  void _listenToMemberNames() {
    _usersSubscription = FirebaseFirestore.instance
        .collection('users')
        .snapshots()
        .listen(
          (snapshot) {
            if (mounted) {
              final List<String> names = [];
              final Map<String, String> statuses = {};
              for (var doc in snapshot.docs) {
                final data = doc.data();
                final name = data['name']?.toString().trim();
                final status = data['status'] ?? 'active';
                if (status == 'deleted') continue;
                if (name != null && name.isNotEmpty) {
                  names.add(name);
                  statuses[name] = status;
                }
              }
              setState(() {
                _memberNames = names;
                _memberStatuses = statuses;
              });
            }
          },
          onError: (e) {
            print("Lỗi khi tải danh sách thành viên từ Firestore: $e");
          },
        );
  }

  void _listenToFirestoreTransactions() {
    _transactionsSubscription = FirebaseFirestore.instance
        .collection('fund')
        .orderBy('date', descending: true)
        .snapshots()
        .listen(
          (snapshot) {
            if (mounted) {
              setState(() {
                _transactions.clear();
                for (var doc in snapshot.docs) {
                  final data = doc.data();
                  DateTime txDate = DateTime.now();
                  if (data['date'] != null) {
                    if (data['date'] is Timestamp) {
                      txDate = (data['date'] as Timestamp).toDate();
                    } else if (data['date'] is String) {
                      txDate = DateTime.tryParse(data['date']) ?? txDate;
                    }
                  }
                  final List<_Contributor> paidMembers = [];
                  if (data['paidMembers'] != null &&
                      data['paidMembers'] is List) {
                    for (var item in data['paidMembers']) {
                      if (item is Map<String, dynamic>) {
                        paidMembers.add(_Contributor.fromJson(item));
                      } else if (item is Map) {
                        paidMembers.add(
                          _Contributor.fromJson(
                            Map<String, dynamic>.from(item),
                          ),
                        );
                      }
                    }
                  }
                  _transactions.add(
                    _OtpTransaction(
                      title: data['title'] ?? '',
                      amount: data['amount'] ?? 0,
                      type: data['type'] ?? 'income',
                      category: data['category'] ?? 'other',
                      date: txDate,
                      paidMembers: paidMembers,
                    ),
                  );
                }
                _isUsingFirestore = true;
              });
            }
          },
          onError: (error) {
            print("Lỗi Firestore Fund, sẽ dùng dữ liệu mẫu: $error");
            if (_transactions.isEmpty) {
              _loadLocalMockData();
            }
            setState(() {
              _isUsingFirestore = false;
            });
          },
        );
  }

  // Khởi tạo các giao dịch mẫu cục bộ
  void _loadLocalMockData() {
    setState(() {
      _transactions.addAll([
        _OtpTransaction(
          title: 'Tiền tài trợ từ hãng Bia Hà Nội',
          amount: 10000000,
          type: 'income',
          category: 'sponsor',
          date: DateTime.now().subtract(const Duration(days: 10)),
        ),
        _OtpTransaction(
          title: 'Đóng quỹ tháng 6 (Cả đội)',
          amount: 1700000,
          type: 'income',
          category: 'monthly',
          date: DateTime.now().subtract(const Duration(days: 5)),
          paidMembers: [
            _Contributor(
              name: 'Nguyễn Đức Viễn',
              amount: 500000,
              type: 'working',
            ),
            _Contributor(name: 'Huynguyen', amount: 200000, type: 'student'),
            _Contributor(
              name: 'Dương Hoàng Anh',
              amount: 500000,
              type: 'working',
            ),
            _Contributor(name: 'Lợi Mssi', amount: 500000, type: 'working'),
          ],
        ),
        _OtpTransaction(
          title: 'Thanh toán tiền thuê sân bóng tháng 5',
          amount: 3200000,
          type: 'expense',
          category: 'pitch',
          date: DateTime.now().subtract(const Duration(days: 3)),
        ),
        _OtpTransaction(
          title: 'Mua nước đá và nước ngọt trận vs Tiger FC',
          amount: 250000,
          type: 'expense',
          category: 'water',
          date: DateTime.now().subtract(const Duration(days: 1)),
        ),
      ]);
    });
  }

  // KIỂM TRA ROLE CỦA USER ĐỂ HIỂN THỊ QUYỀN ADMIN (Nếu lỗi thì fallback sang admin để trải nghiệm)
  Future<void> _checkUserRole() async {
    try {
      final User? user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        final DocumentSnapshot userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .get();

        if (userDoc.exists && mounted) {
          setState(() {
            _userRole = userDoc.get('role') ?? 'admin';
            _isLoadingRole = false;
          });
          return;
        }
      }
    } catch (e) {
      print(
        "Lỗi kiểm tra quyền quỹ (Sẽ dùng quyền Admin làm mặc định để test): $e",
      );
    }
    if (mounted) {
      setState(() {
        _userRole =
            'admin'; // Mặc định là admin để test được nút thêm giao dịch
        _isLoadingRole = false;
      });
    }
  }

  // ĐỊNH DẠNG TIỀN TỆ
  String _formatCurrency(int value) {
    final RegExp reg = RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))');
    return value.toString().replaceAllMapped(reg, (Match m) => '${m[1]}.') +
        ' đ';
  }

  // ICON CHO TỪNG DANH MỤC THU CHI
  IconData _getCategoryIcon(String category) {
    switch (category) {
      case 'pitch':
        return Icons.sports_soccer;
      case 'water':
        return Icons.local_drink;
      case 'sponsor':
        return Icons.card_giftcard;
      case 'monthly':
        return Icons.payments;
      case 'eating':
        return Icons.restaurant;
      default:
        return Icons.swap_horiz;
    }
  }

  Color _getCategoryColor(String category) {
    switch (category) {
      case 'pitch':
        return beerColor;
      case 'water':
        return Colors.blueAccent;
      case 'sponsor':
        return Colors.amber;
      case 'monthly':
        return greenColor;
      case 'eating':
        return Colors.orangeAccent;
      default:
        return Colors.grey;
    }
  }

  String _getCategoryText(String category) {
    switch (category) {
      case 'pitch':
        return 'Tiền sân';
      case 'water':
        return 'Nước uống';
      case 'sponsor':
        return 'Tài trợ';
      case 'monthly':
        return 'Quỹ tháng';
      case 'eating':
        return 'Ăn uống';
      default:
        return 'Khác';
    }
  }

  // DIALOG THÊM GIAO DỊCH CỤC BỘ
  void _showAddTransactionBottomSheet({String? initialPlayer}) {
    final TextEditingController titleController = TextEditingController(
      text: initialPlayer != null
          ? 'Đóng quỹ tháng ${_filterMonth ?? DateTime.now().month} ($initialPlayer)'
          : '',
    );
    final TextEditingController amountController = TextEditingController(
      text: initialPlayer != null ? '500000' : '',
    );
    String txType = 'income'; // 'income' hoặc 'expense'
    String txCategory = 'monthly'; // Danh mục mặc định
    DateTime selectedDate = DateTime.now();
    List<_Contributor> selectedMembers = initialPlayer != null
        ? [_Contributor(name: initialPlayer, amount: 500000, type: 'working')]
        : [];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: secondaryBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalState) {
            return Container(
              height: MediaQuery.of(context).size.height * 0.9,
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom + 20,
                left: 20,
                right: 20,
                top: 20,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Tiêu đề & Đóng
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Thêm Giao Dịch Mới (Local)',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.white60),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                  const Divider(color: Colors.white24),
                  const SizedBox(height: 12),

                  // Phần thân cuộn được
                  Expanded(
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Loại giao dịch (Thu / Chi)
                          Row(
                            children: [
                              Expanded(
                                child: ChoiceChip(
                                  label: const Center(
                                    child: Text(
                                      'THU QUỸ',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  selected: txType == 'income',
                                  selectedColor: greenColor.withValues(
                                    alpha: 0.2,
                                  ),
                                  checkmarkColor: greenColor,
                                  labelStyle: TextStyle(
                                    color: txType == 'income'
                                        ? greenColor
                                        : Colors.grey,
                                  ),
                                  side: BorderSide(
                                    color: txType == 'income'
                                        ? greenColor
                                        : Colors.grey[800]!,
                                  ),
                                  backgroundColor: Colors.transparent,
                                  onSelected: (bool selected) {
                                    if (selected) {
                                      setModalState(() {
                                        txType = 'income';
                                        txCategory = 'monthly';
                                      });
                                    }
                                  },
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: ChoiceChip(
                                  label: const Center(
                                    child: Text(
                                      'CHI QUỸ',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  selected: txType == 'expense',
                                  selectedColor: redColor.withValues(
                                    alpha: 0.2,
                                  ),
                                  checkmarkColor: redColor,
                                  labelStyle: TextStyle(
                                    color: txType == 'expense'
                                        ? redColor
                                        : Colors.grey,
                                  ),
                                  side: BorderSide(
                                    color: txType == 'expense'
                                        ? redColor
                                        : Colors.grey[800]!,
                                  ),
                                  backgroundColor: Colors.transparent,
                                  onSelected: (bool selected) {
                                    if (selected) {
                                      setModalState(() {
                                        txType = 'expense';
                                        txCategory = 'pitch';
                                        selectedMembers.clear();
                                      });
                                    }
                                  },
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),

                          // Tiêu đề/Nội dung
                          TextField(
                            controller: titleController,
                            style: const TextStyle(color: Colors.white),
                            decoration: InputDecoration(
                              labelText: 'Nội dung giao dịch',
                              labelStyle: const TextStyle(
                                color: Colors.white60,
                              ),
                              prefixIcon: const Icon(
                                Icons.description,
                                color: beerColor,
                              ),
                              filled: true,
                              fillColor: primaryBg,
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide(
                                  color: Colors.grey[800]!,
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(color: beerColor),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),

                          // Selectbox Chọn thành viên nộp quỹ
                          if (txType == 'income') ...[
                            const Text(
                              'Thành viên nộp quỹ:',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 8),
                            GestureDetector(
                              onTap: () async {
                                final List<String> allMembers =
                                    _memberNames.isNotEmpty
                                    ? _memberNames
                                    : _fallbackPlayerNames;

                                final List<_Contributor>? result =
                                    await showDialog<List<_Contributor>>(
                                      context: context,
                                      builder: (context) => _MultiSelectDialog(
                                        items: allMembers,
                                        initialSelectedItems: selectedMembers,
                                      ),
                                    );

                                if (result != null) {
                                  setModalState(() {
                                    selectedMembers = result;
                                    // Tính tổng tiền nộp của các thành viên được chọn
                                    int total = 0;
                                    for (var m in selectedMembers) {
                                      total += m.amount;
                                    }
                                    amountController.text = total.toString();
                                  });
                                }
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 14,
                                ),
                                decoration: BoxDecoration(
                                  color: primaryBg,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: Colors.grey[800]!),
                                ),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        selectedMembers.isEmpty
                                            ? 'Chọn thành viên...'
                                            : selectedMembers
                                                  .map((m) {
                                                    if (m.type == 'student')
                                                      return '${m.name} (200k)';
                                                    if (m.type == 'working')
                                                      return '${m.name} (500k)';
                                                    return '${m.name} (${_formatCurrency(m.amount)})';
                                                  })
                                                  .join(', '),
                                        style: TextStyle(
                                          color: selectedMembers.isEmpty
                                              ? Colors.white54
                                              : Colors.white,
                                          fontSize: 14,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    const Icon(
                                      Icons.arrow_drop_down,
                                      color: beerColor,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),
                          ],

                          // Số tiền
                          TextField(
                            controller: amountController,
                            keyboardType: TextInputType.number,
                            style: const TextStyle(color: Colors.white),
                            decoration: InputDecoration(
                              labelText: 'Số tiền (VND)',
                              labelStyle: const TextStyle(
                                color: Colors.white60,
                              ),
                              prefixIcon: const Icon(
                                Icons.monetization_on,
                                color: beerColor,
                              ),
                              filled: true,
                              fillColor: primaryBg,
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide(
                                  color: Colors.grey[800]!,
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(color: beerColor),
                              ),
                            ),
                          ),
                          const SizedBox(height: 20),

                          // Chọn ngày đóng quỹ (Nổi bật hơn)
                          const Text(
                            'Ngày giao dịch:',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 8),
                          GestureDetector(
                            onTap: () async {
                              final DateTime? picked = await showDatePicker(
                                context: context,
                                initialDate: selectedDate,
                                firstDate: DateTime(2020),
                                lastDate: DateTime(2036),
                                builder: (context, child) {
                                  return Theme(
                                    data: Theme.of(context).copyWith(
                                      colorScheme: ColorScheme.dark(
                                        primary: beerColor,
                                        onPrimary: Colors.black,
                                        surface: secondaryBg,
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
                            child: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                vertical: 16,
                                horizontal: 16,
                              ),
                              decoration: BoxDecoration(
                                color: primaryBg,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: beerColor.withValues(alpha: 0.3),
                                  width: 1.5,
                                ),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(
                                    Icons.calendar_month,
                                    color: beerColor,
                                    size: 24,
                                  ),
                                  const SizedBox(width: 12),
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Chọn ngày đóng quỹ',
                                        style: TextStyle(
                                          color: beerColor,
                                          fontSize: 12,
                                          fontWeight: FontWeight.bold,
                                          letterSpacing: 0.5,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        '${selectedDate.day}/${selectedDate.month}/${selectedDate.year}',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 20),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Nút xác nhận thêm giao dịch (Cố định dưới cùng)
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: () {
                        final String title = titleController.text.trim();
                        final int? amount = int.tryParse(
                          amountController.text.trim(),
                        );
                        final messenger = ScaffoldMessenger.of(context);
                        final navigator = Navigator.of(context);

                        if (title.isEmpty || amount == null || amount <= 0) {
                          messenger.showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Vui lòng nhập đầy đủ thông tin hợp lệ!',
                              ),
                            ),
                          );
                          return;
                        }

                        navigator.pop();

                        if (_isUsingFirestore) {
                          FirebaseFirestore.instance
                              .collection('fund')
                              .add({
                                'title': title,
                                'amount': amount,
                                'type': txType,
                                'category': txCategory,
                                'date': Timestamp.fromDate(selectedDate),
                                'paidMembers': txType == 'income'
                                    ? selectedMembers
                                          .map((m) => m.toJson())
                                          .toList()
                                    : [],
                                'createdBy':
                                    FirebaseAuth.instance.currentUser?.uid ??
                                    '',
                                'createdAt': FieldValue.serverTimestamp(),
                              })
                              .then((_) {
                                if (mounted) {
                                  messenger.showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Thêm giao dịch lên Cloud Firestore thành công!',
                                      ),
                                      backgroundColor: greenColor,
                                    ),
                                  );
                                }
                              })
                              .catchError((error) {
                                print(
                                  "Lỗi khi thêm giao dịch lên Firestore: $error",
                                );
                                if (mounted) {
                                  setState(() {
                                    _transactions.insert(
                                      0,
                                      _OtpTransaction(
                                        title: title,
                                        amount: amount,
                                        type: txType,
                                        category: txCategory,
                                        date: selectedDate,
                                        paidMembers: txType == 'income'
                                            ? selectedMembers
                                            : [],
                                      ),
                                    );
                                  });
                                  messenger.showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        'Lỗi Firestore ($error). Đã thêm cục bộ!',
                                      ),
                                      backgroundColor: redColor,
                                    ),
                                  );
                                }
                              });
                        } else {
                          // Thêm trực tiếp vào Local State
                          setState(() {
                            _transactions.insert(
                              0,
                              _OtpTransaction(
                                title: title,
                                amount: amount,
                                type: txType,
                                category: txCategory,
                                date: selectedDate,
                                paidMembers: txType == 'income'
                                    ? selectedMembers
                                    : [],
                              ),
                            );
                          });

                          messenger.showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Thêm giao dịch cục bộ thành công!',
                              ),
                              backgroundColor: greenColor,
                            ),
                          );
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: beerColor,
                        foregroundColor: Colors.black,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        'THÊM GIAO DỊCH',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildContributionTableSliver() {
    if (_filterMonth == null) {
      return const SliverFillRemaining(
        hasScrollBody: false,
        child: Center(
          child: Padding(
            padding: EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.filter_alt, size: 48, color: Colors.grey),
                const SizedBox(height: 12),
                Text(
                  'Vui lòng chọn một tháng cụ thể để xem bảng đóng quỹ.',
                  style: TextStyle(color: Colors.grey, fontSize: 14),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      );
    }

    final List<String> allMembers = _memberNames.isNotEmpty
        ? _memberNames
        : _fallbackPlayerNames;

    final Map<String, _Contributor> contributorsMap = {};
    for (var tx in _transactions) {
      if (tx.type == 'income' &&
          tx.date.month == _filterMonth &&
          tx.date.year == _filterYear) {
        for (var contributor in tx.paidMembers) {
          contributorsMap[contributor.name] = contributor;
        }
      }
    }

    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      sliver: SliverList(
        delegate: SliverChildBuilderDelegate((context, index) {
          final memberName = allMembers[index];
          final paidInfo = contributorsMap[memberName];
          final bool hasPaid = paidInfo != null;
          final String status = _memberStatuses[memberName] ?? 'active';
          final bool isDeleted = status == 'deleted';

          Widget rowContent = Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: secondaryBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isDeleted
                    ? Colors.redAccent.withValues(alpha: 0.3)
                    : hasPaid
                    ? greenColor.withValues(alpha: 0.2)
                    : borderColor,
              ),
            ),
            child: Row(
              children: [
                // Biểu tượng trạng thái
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: isDeleted
                        ? Colors.grey.withValues(alpha: 0.1)
                        : hasPaid
                        ? greenColor.withValues(alpha: 0.12)
                        : Colors.grey.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    isDeleted
                        ? Icons.remove_circle_outline
                        : hasPaid
                        ? Icons.check_circle
                        : Icons.help_outline,
                    color: isDeleted
                        ? Colors.redAccent
                        : hasPaid
                        ? greenColor
                        : Colors.grey,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 14),
                // Thông tin đóng quỹ
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        memberName,
                        style: TextStyle(
                          color: isDeleted ? Colors.grey : textColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        isDeleted
                            ? 'Đội trưởng đã xóa thành viên khỏi đội bóng'
                            : hasPaid
                            ? 'Đã nộp: ${paidInfo.type == 'student'
                                  ? "Sinh viên (200k)"
                                  : paidInfo.type == 'working'
                                  ? "Đi làm (500k)"
                                  : "Khác (${_formatCurrency(paidInfo.amount)})"}'
                            : 'Chưa đóng quỹ tháng $_filterMonth',
                        style: TextStyle(
                          color: isDeleted
                              ? Colors.redAccent.withValues(alpha: 0.8)
                              : hasPaid
                              ? greenColor
                              : subtitleColor,
                          fontSize: 11,
                          fontWeight: isDeleted
                              ? FontWeight.bold
                              : FontWeight.normal,
                        ),
                      ),
                    ],
                  ),
                ),
                // Nút đóng nhanh cho Admin
                if (!hasPaid &&
                    !isDeleted &&
                    !_isLoadingRole &&
                    _userRole == 'admin')
                  ElevatedButton.icon(
                    onPressed: () => _showAddTransactionBottomSheet(
                      initialPlayer: memberName,
                    ),
                    icon: const Icon(Icons.add, size: 12),
                    label: const Text(
                      'Đóng nhanh',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: beerColor,
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 0,
                      ),
                      minimumSize: const Size(60, 28),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
              ],
            ),
          );

          if (isDeleted) {
            rowContent = Opacity(opacity: 0.4, child: rowContent);
          }

          return rowContent;
        }, childCount: allMembers.length),
      ),
    );
  }

  Widget _buildEatingSplitSliver() {
    final List<String> activeMembers = _memberNames.isNotEmpty
        ? _memberNames
        : _fallbackPlayerNames;

    // Tự động khởi tạo nếu chưa
    if (!_initializedEatingMembers) {
      _selectedEatingMembers.clear();
      _selectedEatingMembers.addAll(activeMembers);
      _initializedEatingMembers = true;
    }

    // Lọc lại phòng trường hợp danh sách activeMembers thay đổi
    final List<String> displayMembers = activeMembers;

    // Lấy số tiền và tính toán
    final int totalAmount =
        int.tryParse(_eatingAmountController.text.replaceAll('.', '').trim()) ??
        0;
    final int selectedCount = _selectedEatingMembers
        .intersection(displayMembers.toSet())
        .length;
    final int splitAmount = selectedCount > 0
        ? (totalAmount ~/ selectedCount)
        : 0;

    return SliverList(
      delegate: SliverChildListDelegate([
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Ô nhập tổng tiền
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: secondaryBg,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: borderColor),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Nhập tổng chi phí bữa ăn:',
                      style: TextStyle(
                        color: beerColor,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _eatingAmountController,
                      keyboardType: TextInputType.number,
                      style: TextStyle(
                        color: textColor,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                      onChanged: (val) {
                        _showEatingQR =
                            false; // Ẩn QR code khi số tiền thay đổi
                        // Định dạng phân tách nghìn khi nhập cho dễ nhìn
                        if (val.isNotEmpty) {
                          final clean = val.replaceAll('.', '');
                          final formatted = _formatNumberString(clean);
                          if (formatted != val) {
                            _eatingAmountController.text = formatted;
                            _eatingAmountController.selection =
                                TextSelection.fromPosition(
                                  TextPosition(offset: formatted.length),
                                );
                          }
                        }
                        setState(() {});
                      },
                      decoration: InputDecoration(
                        hintText: 'Nhập số tiền (VND)...',
                        hintStyle: const TextStyle(
                          color: Colors.grey,
                          fontSize: 16,
                        ),
                        prefixIcon: const Icon(
                          Icons.restaurant,
                          color: beerColor,
                        ),
                        suffixText: 'đ',
                        suffixStyle: const TextStyle(
                          color: beerColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                        filled: true,
                        fillColor: primaryBg,
                        contentPadding: const EdgeInsets.symmetric(
                          vertical: 14,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: borderColor),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                            color: beerColor,
                            width: 1.5,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Thống kê chia tiền ăn uống
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: isDark
                        ? [const Color(0xFF2E2400), const Color(0xFF1E1E1E)]
                        : [const Color(0xFFFFF8E1), Colors.white],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: beerColor.withValues(alpha: 0.3)),
                  boxShadow: [
                    BoxShadow(
                      color: beerColor.withValues(alpha: 0.05),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    const Text(
                      'TỔNG HỢP CHIA TIỀN',
                      style: TextStyle(
                        color: beerColor,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.5,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Tổng tiền ăn:',
                          style: TextStyle(color: Colors.grey, fontSize: 14),
                        ),
                        Text(
                          _formatCurrency(totalAmount),
                          style: TextStyle(
                            color: textColor,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Số người chia:',
                          style: TextStyle(color: Colors.grey, fontSize: 14),
                        ),
                        Text(
                          '$selectedCount người',
                          style: TextStyle(
                            color: textColor,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Divider(color: borderColor, height: 1),
                    const SizedBox(height: 12),
                    Column(
                      children: [
                        const Text(
                          'MỖI NGƯỜI PHẢI TRẢ',
                          style: TextStyle(
                            color: Colors.grey,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _formatCurrency(splitAmount),
                          style: const TextStyle(
                            color: beerColor,
                            fontSize: 28,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Tiêu đề danh sách chọn
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'DANH SÁCH THÀNH VIÊN ($selectedCount/${displayMembers.length})',
                    style: TextStyle(
                      color: textColor,
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.0,
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      setState(() {
                        if (_selectedEatingMembers.length ==
                            displayMembers.length) {
                          _selectedEatingMembers.clear();
                        } else {
                          _selectedEatingMembers.addAll(displayMembers);
                        }
                      });
                    },
                    child: Text(
                      _selectedEatingMembers.length == displayMembers.length
                          ? 'Bỏ chọn hết'
                          : 'Chọn hết',
                      style: const TextStyle(
                        color: beerColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),

        // Danh sách các thành viên đóng quỹ ăn uống
        ...displayMembers.map((memberName) {
          final isSelected = _selectedEatingMembers.contains(memberName);
          return Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 16.0,
              vertical: 4.0,
            ),
            child: Container(
              decoration: BoxDecoration(
                color: secondaryBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isSelected
                      ? beerColor.withValues(alpha: 0.3)
                      : borderColor,
                ),
              ),
              child: CheckboxListTile(
                title: Row(
                  children: [
                    // Icon đại diện hoặc chữ cái đầu tiên
                    CircleAvatar(
                      backgroundColor: isSelected
                          ? beerColor
                          : Colors.grey[800],
                      radius: 18,
                      child: Text(
                        memberName.isNotEmpty
                            ? memberName[0].toUpperCase()
                            : 'C',
                        style: TextStyle(
                          color: isSelected ? Colors.black : Colors.white70,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        memberName,
                        style: TextStyle(
                          color: isSelected ? textColor : Colors.grey,
                          fontWeight: isSelected
                              ? FontWeight.bold
                              : FontWeight.normal,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ],
                ),
                subtitle: Padding(
                  padding: const EdgeInsets.only(left: 48.0),
                  child: Text(
                    isSelected
                        ? 'Chia phần: +${_formatCurrency(splitAmount)}'
                        : 'Không tham gia',
                    style: TextStyle(
                      color: isSelected ? beerColor : Colors.grey,
                      fontWeight: isSelected
                          ? FontWeight.bold
                          : FontWeight.normal,
                      fontSize: 12,
                    ),
                  ),
                ),
                value: isSelected,
                activeColor: beerColor,
                checkColor: Colors.black,
                onChanged: (bool? val) {
                  setState(() {
                    _showEatingQR =
                        false; // Ẩn QR code khi thay đổi người tham gia
                    if (val == true) {
                      _selectedEatingMembers.add(memberName);
                    } else {
                      _selectedEatingMembers.remove(memberName);
                    }
                  });
                },
              ),
            ),
          );
        }),

        // Nút Thanh toán chỉ hiển thị đối với admin khi có số tiền > 0
        if (!_isLoadingRole &&
            _userRole == 'admin' &&
            totalAmount > 0 &&
            selectedCount > 0)
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 16.0,
              vertical: 24.0,
            ),
            child: SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton.icon(
                onPressed: () => _showPaymentDialog(splitAmount),
                icon: const Icon(Icons.check_circle_outline, size: 22),
                label: const Text(
                  'THANH TOÁN',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    letterSpacing: 0.5,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: beerColor,
                  foregroundColor: Colors.black,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  elevation: 4,
                ),
              ),
            ),
          ),
      ]),
    );
  }

  // Định dạng số phân tách hàng ngàn
  String _formatNumberString(String value) {
    if (value.isEmpty) return '';
    final numVal = int.tryParse(value);
    if (numVal == null) return value;
    final RegExp reg = RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))');
    return numVal.toString().replaceAllMapped(reg, (Match m) => '${m[1]}.');
  }

  void _showPaymentDialog(int splitAmount) {
    String currentQrPath = 'assets/images/QR.jpg';
    String qrTitle = 'MÃ QR CỦA ĐỘI TRƯỞNG';

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final bool isDark = Theme.of(context).brightness == Brightness.dark;
            final Color unselectedBg = isDark
                ? const Color(0xFF333333)
                : const Color(0xFFE0E0E0);
            final Color unselectedText = isDark
                ? Colors.white70
                : Colors.black87;

            return AlertDialog(
              backgroundColor: secondaryBg,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              insetPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 24,
              ),
              content: SizedBox(
                width: MediaQuery.of(context).size.width * 0.88,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SizedBox(height: 12),
                    const Icon(
                      Icons.monetization_on,
                      color: beerColor,
                      size: 54,
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'SỐ TIỀN MỖI NGƯỜI PHẢI TRẢ',
                      style: TextStyle(
                        color: Colors.grey,
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _formatCurrency(splitAmount),
                      style: const TextStyle(
                        color: beerColor,
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      qrTitle,
                      style: const TextStyle(
                        color: Colors.grey,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      width: 280,
                      height: 330,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: beerColor, width: 2.5),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(13),
                        child: Transform.scale(
                          scale:
                              1.35, // Phóng to mã QR để lấp đầy khoảng trắng và dễ quét hơn
                          child: Transform.translate(
                            offset: const Offset(
                              0,
                              20,
                            ), // Dịch chuyển ảnh xuống dưới 20px để căn giữa hoàn hảo
                            child: Image.asset(
                              currentQrPath,
                              fit: BoxFit.cover,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: SizedBox(
                            height: 40,
                            child: ElevatedButton(
                              onPressed: () {
                                setDialogState(() {
                                  currentQrPath = 'assets/images/QR.jpg';
                                  qrTitle = 'MÃ QR CỦA ĐỘI TRƯỞNG';
                                });
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor:
                                    currentQrPath == 'assets/images/QR.jpg'
                                    ? beerColor
                                    : unselectedBg,
                                foregroundColor:
                                    currentQrPath == 'assets/images/QR.jpg'
                                    ? Colors.black
                                    : unselectedText,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                              child: const Text(
                                'QR Anh Hùng đội trưởng',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: SizedBox(
                            height: 40,
                            child: ElevatedButton(
                              onPressed: () {
                                setDialogState(() {
                                  currentQrPath =
                                      'assets/images/QRlehunganh.jpg';
                                  qrTitle = 'MÃ QR ANH LÊ HÙNG ANH';
                                });
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor:
                                    currentQrPath ==
                                        'assets/images/QRlehunganh.jpg'
                                    ? beerColor
                                    : unselectedBg,
                                foregroundColor:
                                    currentQrPath ==
                                        'assets/images/QRlehunganh.jpg'
                                    ? Colors.black
                                    : unselectedText,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                              child: const Text(
                                'QR Anh Lê Hùng Anh',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.pop(context);
                          setState(() {
                            _eatingAmountController.clear();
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
                          'ĐỒNG Ý',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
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

  @override
  Widget build(BuildContext context) {
    // Tính toán số dư dựa trên dữ liệu cục bộ (Tổng số dư thực tế của Quỹ)
    int totalIncome = 0;
    int totalExpense = 0;
    for (var tx in _transactions) {
      if (tx.type == 'income') {
        totalIncome += tx.amount;
      } else {
        totalExpense += tx.amount;
      }
    }
    final int balance = totalIncome - totalExpense;

    // Lọc giao dịch hiển thị theo bộ lọc Tháng/Năm được chọn
    final filteredTxs = _transactions.where((tx) {
      final matchesYear = tx.date.year == _filterYear;
      final matchesMonth =
          _filterMonth == null || tx.date.month == _filterMonth;
      return matchesYear && matchesMonth;
    }).toList();

    return Scaffold(
      backgroundColor: primaryBg,
      appBar: AppBar(
        title: const Text(
          'Quỹ Đội Bóng',
          style: TextStyle(
            color: beerColor,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.2,
          ),
        ),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          // 1. Card Dashboard
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 16.0,
                vertical: 8.0,
              ),
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: secondaryBg,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: borderColor),
                  boxShadow: [
                    BoxShadow(
                      color: isDark
                          ? Colors.black.withValues(alpha: 0.3)
                          : Colors.black.withValues(alpha: 0.05),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Text(
                      'SỐ DƯ QUỸ HIỆN TẠI',
                      style: TextStyle(
                        color: subtitleColor,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1.5,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _formatCurrency(balance),
                      style: TextStyle(
                        color: balance >= 0 ? beerColor : redColor,
                        fontSize: 32,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Divider(color: borderColor, height: 1),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        // Tổng thu
                        Expanded(
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: greenColor.withValues(alpha: 0.1),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.arrow_downward,
                                  color: greenColor,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Tổng Thu',
                                      style: TextStyle(
                                        color: subtitleColor,
                                        fontSize: 11,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      _formatCurrency(totalIncome),
                                      style: const TextStyle(
                                        color: greenColor,
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(height: 30, width: 1, color: borderColor),
                        // Tổng chi
                        Expanded(
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              const SizedBox(width: 10),
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: redColor.withValues(alpha: 0.1),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.arrow_upward,
                                  color: redColor,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Tổng Chi',
                                      style: TextStyle(
                                        color: subtitleColor,
                                        fontSize: 11,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      _formatCurrency(totalExpense),
                                      style: const TextStyle(
                                        color: redColor,
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),

          // 2. Bộ lọc Tháng/Năm
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 16.0,
                vertical: 8.0,
              ),
              child: Row(
                children: [
                  // Lọc Tháng
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: secondaryBg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: borderColor),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<int?>(
                          value: _filterMonth,
                          dropdownColor: secondaryBg,
                          style: TextStyle(
                            color: textColor,
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                          icon: const Icon(
                            Icons.arrow_drop_down,
                            color: beerColor,
                          ),
                          hint: const Text(
                            'Tháng',
                            style: TextStyle(color: Colors.grey),
                          ),
                          isExpanded: true,
                          items: [
                            const DropdownMenuItem<int?>(
                              value: null,
                              child: Text('Tất cả tháng'),
                            ),
                            ...List.generate(12, (index) {
                              return DropdownMenuItem<int?>(
                                value: index + 1,
                                child: Text('Tháng ${index + 1}'),
                              );
                            }),
                          ],
                          onChanged: (val) {
                            setState(() {
                              _filterMonth = val;
                            });
                          },
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  // Lọc Năm
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: secondaryBg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: borderColor),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<int>(
                          value: _filterYear,
                          dropdownColor: secondaryBg,
                          style: TextStyle(
                            color: textColor,
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                          icon: const Icon(
                            Icons.arrow_drop_down,
                            color: beerColor,
                          ),
                          isExpanded: true,
                          items: List.generate(17, (index) => 2020 + index).map(
                            (year) {
                              return DropdownMenuItem<int>(
                                value: year,
                                child: Text('Năm $year'),
                              );
                            },
                          ).toList(),
                          onChanged: (val) {
                            if (val != null) {
                              setState(() {
                                _filterYear = val;
                              });
                            }
                          },
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // 3. Tab chuyển đổi
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 16.0,
                vertical: 12.0,
              ),
              child: Container(
                height: 48,
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1E1E1E) : Colors.grey[200],
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: borderColor),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => _activeTab = 'history'),
                        child: Container(
                          decoration: BoxDecoration(
                            color: _activeTab == 'history'
                                ? beerColor
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            'Lịch sử',
                            style: TextStyle(
                              color: _activeTab == 'history'
                                  ? Colors.black
                                  : subtitleColor,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => _activeTab = 'table'),
                        child: Container(
                          decoration: BoxDecoration(
                            color: _activeTab == 'table'
                                ? beerColor
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            'Đóng quỹ',
                            style: TextStyle(
                              color: _activeTab == 'table'
                                  ? Colors.black
                                  : subtitleColor,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => _activeTab = 'eating'),
                        child: Container(
                          decoration: BoxDecoration(
                            color: _activeTab == 'eating'
                                ? beerColor
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            'Chia tiền ăn',
                            style: TextStyle(
                              color: _activeTab == 'eating'
                                  ? Colors.black
                                  : subtitleColor,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Lịch sử giao dịch header (Chỉ hiển thị khi chọn Tab lịch sử)
          if (_activeTab == 'history')
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.only(
                  left: 18.0,
                  top: 10.0,
                  bottom: 8.0,
                ),
                child: Text(
                  _filterMonth == null
                      ? 'LỊCH SỬ GIAO DỊCH NĂM $_filterYear'
                      : 'LỊCH SỬ GIAO DỊCH THÁNG $_filterMonth/$_filterYear',
                  style: TextStyle(
                    color: textColor,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2,
                  ),
                ),
              ),
            )
          else if (_activeTab == 'table')
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.only(
                  left: 18.0,
                  top: 10.0,
                  bottom: 8.0,
                ),
                child: Text(
                  'BẢNG THỐNG KÊ ĐÓNG QUỸ THÁNG $_filterMonth/$_filterYear',
                  style: TextStyle(
                    color: textColor,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2,
                  ),
                ),
              ),
            )
          else
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.only(
                  left: 18.0,
                  top: 10.0,
                  bottom: 8.0,
                ),
                child: Text(
                  'CHIA SẺ CHI PHÍ ĂN UỐNG',
                  style: TextStyle(
                    color: textColor,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2,
                  ),
                ),
              ),
            ),

          // Danh sách các giao dịch hoặc Bảng đóng quỹ dựa trên Tab hiện tại
          if (_activeTab == 'history') ...[
            if (filteredTxs.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Text(
                      'Không có giao dịch nào trong khoảng thời gian này.',
                      style: TextStyle(color: subtitleColor, fontSize: 14),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              )
            else
              SliverList(
                delegate: SliverChildBuilderDelegate((context, index) {
                  final tx = filteredTxs[index];
                  final bool isIncome = tx.type == 'income';

                  return Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16.0,
                      vertical: 6.0,
                    ),
                    child: Container(
                      decoration: BoxDecoration(
                        color: secondaryBg,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: borderColor),
                      ),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 6,
                        ),
                        leading: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: _getCategoryColor(
                              tx.category,
                            ).withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            _getCategoryIcon(tx.category),
                            color: _getCategoryColor(tx.category),
                            size: 24,
                          ),
                        ),
                        title: Text(
                          tx.title,
                          style: TextStyle(
                            color: textColor,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isDark
                                          ? Colors.white10
                                          : Colors.black12,
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Text(
                                      _getCategoryText(tx.category),
                                      style: TextStyle(
                                        color: subtitleColor,
                                        fontSize: 10,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    '${tx.date.day}/${tx.date.month}/${tx.date.year}',
                                    style: TextStyle(
                                      color: subtitleColor,
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                              if (tx.paidMembers.isNotEmpty) ...[
                                const SizedBox(height: 6),
                                Text(
                                  'Thành viên: ${tx.paidMembers.map((m) {
                                    if (m.type == 'student') return '${m.name} (200k)';
                                    if (m.type == 'working') return '${m.name} (500k)';
                                    return '${m.name} (${_formatCurrency(m.amount)})';
                                  }).join(", ")}',
                                  style: const TextStyle(
                                    color: beerColor,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        trailing: Text(
                          '${isIncome ? "+" : "-"}${_formatCurrency(tx.amount)}',
                          style: TextStyle(
                            color: isIncome ? greenColor : redColor,
                            fontWeight: FontWeight.w900,
                            fontSize: 15,
                          ),
                        ),
                      ),
                    ),
                  );
                }, childCount: filteredTxs.length),
              ),
          ] else if (_activeTab == 'table') ...[
            _buildContributionTableSliver(),
          ] else ...[
            _buildEatingSplitSliver(),
          ],

          const SliverToBoxAdapter(child: SizedBox(height: 80)),
        ],
      ),
      // FLOATING ACTION BUTTON (DÙNG ĐỂ THÊM GIAO DỊCH TEST TRỰC TIẾP LÊN LOCAL)
      floatingActionButton: (!_isLoadingRole && _userRole == 'admin')
          ? FloatingActionButton(
              onPressed: () => _showAddTransactionBottomSheet(),
              backgroundColor: beerColor,
              foregroundColor: Colors.black,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Icon(Icons.add, size: 28),
            )
          : null,
    );
  }
}

class _MultiSelectDialog extends StatefulWidget {
  final List<String> items;
  final List<_Contributor> initialSelectedItems;

  const _MultiSelectDialog({
    required this.items,
    required this.initialSelectedItems,
  });

  @override
  State<_MultiSelectDialog> createState() => _MultiSelectDialogState();
}

class _MultiSelectDialogState extends State<_MultiSelectDialog> {
  final Map<String, _Contributor> _selectedMap = {};
  final Map<String, TextEditingController> _customAmountControllers = {};
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    for (var contributor in widget.initialSelectedItems) {
      _selectedMap[contributor.name] = contributor;
      if (contributor.type == 'other') {
        _customAmountControllers[contributor.name] = TextEditingController(
          text: contributor.amount.toString(),
        );
      }
    }
  }

  @override
  void dispose() {
    for (var controller in _customAmountControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filteredItems = widget.items
        .where(
          (item) => item.toLowerCase().contains(_searchQuery.toLowerCase()),
        )
        .toList();

    return AlertDialog(
      backgroundColor: const Color(0xFF1E1E1E),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: const Text(
        'Chọn thành viên đóng quỹ',
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: 18,
        ),
      ),
      content: SizedBox(
        width: double.maxFinite,
        height: 400,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              onChanged: (value) {
                setState(() {
                  _searchQuery = value;
                });
              },
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'Tìm kiếm cầu thủ...',
                hintStyle: const TextStyle(color: Colors.white54, fontSize: 14),
                prefixIcon: const Icon(
                  Icons.search,
                  color: Color(0xFFFFC107),
                  size: 20,
                ),
                filled: true,
                fillColor: const Color(0xFF121212),
                contentPadding: const EdgeInsets.symmetric(vertical: 10),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: Colors.grey[800]!),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: Color(0xFFFFC107)),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: ListView.builder(
                itemCount: filteredItems.length,
                itemBuilder: (context, index) {
                  final playerName = filteredItems[index];
                  final isSelected = _selectedMap.containsKey(playerName);
                  final currentContributor = _selectedMap[playerName];

                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? Colors.white.withValues(alpha: 0.05)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: isSelected
                            ? const Color(0xFFFFC107).withValues(alpha: 0.3)
                            : Colors.transparent,
                      ),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CheckboxListTile(
                          title: Text(
                            playerName,
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: isSelected
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                            ),
                          ),
                          value: isSelected,
                          activeColor: const Color(0xFFFFC107),
                          checkColor: Colors.black,
                          controlAffinity: ListTileControlAffinity.leading,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 8,
                          ),
                          onChanged: (bool? checked) {
                            setState(() {
                              if (checked == true) {
                                _selectedMap[playerName] = _Contributor(
                                  name: playerName,
                                  amount: 500000,
                                  type: 'working',
                                );
                              } else {
                                _selectedMap.remove(playerName);
                                _customAmountControllers[playerName]?.dispose();
                                _customAmountControllers.remove(playerName);
                              }
                            });
                          },
                        ),
                        if (isSelected && currentContributor != null) ...[
                          Padding(
                            padding: const EdgeInsets.only(
                              left: 48.0,
                              right: 16.0,
                              bottom: 12.0,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Text(
                                      'Mức đóng: ',
                                      style: TextStyle(
                                        color: Colors.white60,
                                        fontSize: 12,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Container(
                                        height: 36,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                        ),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFF121212),
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                          border: Border.all(
                                            color: Colors.grey[800]!,
                                          ),
                                        ),
                                        child: DropdownButtonHideUnderline(
                                          child: DropdownButton<String>(
                                            value: currentContributor.type,
                                            dropdownColor: const Color(
                                              0xFF1E1E1E,
                                            ),
                                            icon: const Icon(
                                              Icons.arrow_drop_down,
                                              color: Color(0xFFFFC107),
                                              size: 18,
                                            ),
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 12,
                                            ),
                                            items: const [
                                              DropdownMenuItem(
                                                value: 'student',
                                                child: Text(
                                                  '200.000 đ (Sinh viên)',
                                                ),
                                              ),
                                              DropdownMenuItem(
                                                value: 'working',
                                                child: Text(
                                                  '500.000 đ (Đi làm)',
                                                ),
                                              ),
                                              DropdownMenuItem(
                                                value: 'other',
                                                child: Text(
                                                  'Khác (Tự nhập tiền)',
                                                ),
                                              ),
                                            ],
                                            onChanged: (String? newType) {
                                              if (newType != null) {
                                                setState(() {
                                                  int amount = 500000;
                                                  if (newType == 'student') {
                                                    amount = 200000;
                                                  } else if (newType ==
                                                      'other') {
                                                    amount = 0;
                                                    _customAmountControllers[playerName] =
                                                        TextEditingController(
                                                          text: '0',
                                                        );
                                                  } else {
                                                    _customAmountControllers[playerName]
                                                        ?.dispose();
                                                    _customAmountControllers
                                                        .remove(playerName);
                                                  }

                                                  _selectedMap[playerName] =
                                                      _Contributor(
                                                        name: playerName,
                                                        amount: amount,
                                                        type: newType,
                                                      );
                                                });
                                              }
                                            },
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                if (currentContributor.type == 'other') ...[
                                  const SizedBox(height: 8),
                                  Row(
                                    children: [
                                      const Text(
                                        'Số tiền (đ): ',
                                        style: TextStyle(
                                          color: Colors.white60,
                                          fontSize: 12,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: SizedBox(
                                          height: 36,
                                          child: TextField(
                                            controller:
                                                _customAmountControllers[playerName],
                                            keyboardType: TextInputType.number,
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 12,
                                            ),
                                            onChanged: (val) {
                                              final parsed =
                                                  int.tryParse(val.trim()) ?? 0;
                                              setState(() {
                                                _selectedMap[playerName] =
                                                    _Contributor(
                                                      name: playerName,
                                                      amount: parsed,
                                                      type: 'other',
                                                    );
                                              });
                                            },
                                            decoration: InputDecoration(
                                              contentPadding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 10,
                                                    vertical: 0,
                                                  ),
                                              filled: true,
                                              fillColor: const Color(
                                                0xFF121212,
                                              ),
                                              enabledBorder: OutlineInputBorder(
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                                borderSide: BorderSide(
                                                  color: Colors.grey[800]!,
                                                ),
                                              ),
                                              focusedBorder: OutlineInputBorder(
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                                borderSide: const BorderSide(
                                                  color: Color(0xFFFFC107),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Hủy', style: TextStyle(color: Colors.white54)),
        ),
        ElevatedButton(
          onPressed: () {
            Navigator.pop(context, _selectedMap.values.toList());
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFFFFC107),
            foregroundColor: Colors.black,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          child: const Text(
            'Xác nhận',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }
}
