import 'package:flutter/material.dart';

class IntroScreen extends StatefulWidget {
  const IntroScreen({super.key});

  @override
  State<IntroScreen> createState() => _IntroScreenState();
}

class _IntroScreenState extends State<IntroScreen> {
  static const Color primaryBg = Color(0xFF121212); // Nền đen thui
  static const Color secondaryBg = Color(0xFF1E1E1E); // Xám đen cho Card
  static const Color beerColor = Color(0xFFFFC107); // Vàng Bia đẳng cấp

  final PageController _pageController = PageController();
  int _currentPage = 0;

  final List<String> _images = [
    'assets/images/nhau.jpg',
    'assets/images/nhau2.jpg',
    'assets/images/nhau3.jpg',
    'assets/images/nhau4.jpg',
    'assets/images/nhau5.jpg',
    'assets/images/nhau6.jpg',
    'assets/images/nhau7.jpg',
  ];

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
        title: const Text(
          'Giới Thiệu FC Beer',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. BANNER LƯN HÌNH ẢNH (SLIDER CUỘN NGANG)
              Stack(
                alignment: Alignment.bottomCenter,
                children: [
                  Container(
                    height: 220,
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
                  color: Colors.white70,
                  fontSize: 14,
                  fontStyle: FontStyle.italic,
                ),
              ),
              const Divider(color: Colors.grey, height: 32, thickness: 0.5),

              // 3. THÔNG TIN CHUNG
              _buildSectionTitle('Thông Tin Đội Bóng'),
              const SizedBox(height: 12),
              _buildInfoRow(Icons.calendar_today, 'Ngày thành lập', '2015'),
              _buildInfoRow(Icons.place, 'Sân nhà', 'Sân Nguyễn Dương'),
              _buildInfoRow(Icons.sports_soccer, 'Màu áo truyền thống', 'Màu Trắng và Xanh Nhạt'),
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
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        color: Colors.white,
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
          Text(
            '$label:',
            style: const TextStyle(color: Colors.white70, fontSize: 14),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                color: Colors.white,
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
        border: Border.all(color: Colors.grey[800]!, width: 1),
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
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            content,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 13,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}
