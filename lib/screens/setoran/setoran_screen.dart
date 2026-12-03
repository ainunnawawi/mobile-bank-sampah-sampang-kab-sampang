import 'package:flutter/material.dart';
import '../../utils/app_colors.dart';
import '../../services/api_service.dart';
import '../../models/setoran_model.dart';
import 'detail_setoran_screen.dart';
import '../penarikan/penarikan_screen.dart';
import '../ranking/ranking_screen.dart';
import '../profile/profile_screen.dart';

class SetoranScreen extends StatefulWidget {
  const SetoranScreen({super.key});

  @override
  State<SetoranScreen> createState() => _SetoranScreenState();
}

class _SetoranScreenState extends State<SetoranScreen> {
  static const int _pageSize = 10;
  int _visibleLimit = _pageSize;

  int _selectedFilter = 0; // 0: Semua, 1: Sampah, 2: Masuk
  late Future<List<SetoranModel>> _setoranFuture;

  @override
  void initState() {
    super.initState();
    _refreshData();
  }

  void _refreshData() {
    setState(() {
      _visibleLimit = _pageSize;
      _setoranFuture = ApiService.getRiwayatSetoran();
    });
  }

  String _normalizeStatusLabel(String rawStatus) {
    final s = rawStatus.trim().toLowerCase();
    if (s.isEmpty) return 'Disetujui';
    if (s.contains('tolak') || s.contains('batal') || s.contains('reject')) {
      return 'Ditolak';
    }
    if (s.contains('menunggu') || s.contains('pending') || s.contains('aju')) {
      return 'Menunggu';
    }
    if (s.contains('setuju') || s.contains('selesai') || s.contains('approv') || s.contains('berhasil')) {
      return 'Disetujui';
    }
    return rawStatus;
  }

  Widget _buildStatusBadge(String rawStatus) {
    final label = _normalizeStatusLabel(rawStatus);
    final lower = label.toLowerCase();

    Color bgColor = Colors.orange.withValues(alpha: 0.16);
    Color textColor = Colors.orange.shade900;

    if (lower.contains('setuju') || lower.contains('selesai')) {
      bgColor = const Color(0xFF4CAF50).withValues(alpha: 0.16);
      textColor = const Color(0xFF2E7D32);
    } else if (lower.contains('tolak') || lower.contains('batal')) {
      bgColor = Colors.red.withValues(alpha: 0.16);
      textColor = Colors.red.shade800;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          color: textColor,
        ),
      ),
    );
  }

  String _ringkasanItemSetoran(SetoranModel item) {
    if (item.details.isNotEmpty) {
      final names = item.details.map((d) => d.namaJenis).toList();
      final totalBerat = item.details.fold<double>(0, (sum, d) => sum + d.berat);
      final beratStr = totalBerat == totalBerat.roundToDouble()
          ? totalBerat.toInt().toString()
          : totalBerat.toStringAsFixed(2).replaceAll(RegExp(r'0+$'), '').replaceAll(RegExp(r'\.$'), '');
      return '${names.join(', ')} • $beratStr kg (${item.details.length} jenis)';
    }

    if (item.keterangan != null && item.keterangan!.trim().isNotEmpty) {
      return '${item.keterangan!.trim()} • ${item.berat} kg';
    }
    return 'Setoran Sampah • ${item.berat} kg';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primarySage,
      body: SafeArea(
        child: Column(
          children: [
            // 1. HEADER TITLE
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back_rounded, color: AppColors.textDark, size: 28),
                    onPressed: () => Navigator.pop(context),
                  ),
                  const Expanded(
                    child: Text(
                      'Riwayat Setoran',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textDark,
                      ),
                    ),
                  ),
                  const SizedBox(width: 48),
                ],
              ),
            ),

            // 2. FILTER CHIPS (Semua, Sampah, Masuk)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 8.0),
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    _buildFilterChip('Semua', 0),
                    _buildFilterChip('Sampah', 1),
                    _buildFilterChip('Masuk', 2),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 10),

            // 3. DAFTAR RIWAYAT SETORAN
            Expanded(
              child: RefreshIndicator(
                onRefresh: () async => _refreshData(),
                child: FutureBuilder<List<SetoranModel>>(
                  future: _setoranFuture,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(
                        child: CircularProgressIndicator(color: AppColors.textDark),
                      );
                    }

                    final listSetoran = snapshot.data ?? [];

                    if (listSetoran.isEmpty) {
                      return const Center(
                        child: Text(
                          'Belum ada riwayat setoran',
                          style: TextStyle(color: Colors.black45),
                        ),
                      );
                    }

                    final int totalItems = listSetoran.length;
                    final int itemCountToShow =
                        totalItems < _visibleLimit ? totalItems : _visibleLimit;
                    final bool hasMore = totalItems > itemCountToShow;

                    return ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                      itemCount: itemCountToShow + (hasMore ? 1 : 0),
                      itemBuilder: (context, index) {
                        if (hasMore && index == itemCountToShow) {
                          return Padding(
                            padding: const EdgeInsets.only(top: 4, bottom: 12),
                            child: OutlinedButton(
                              onPressed: () {
                                setState(() {
                                  _visibleLimit += _pageSize;
                                });
                              },
                              style: OutlinedButton.styleFrom(
                                backgroundColor: Colors.white.withValues(alpha: 0.9),
                                side: const BorderSide(color: AppColors.primarySage),
                                padding: const EdgeInsets.symmetric(vertical: 11),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              child: Text(
                                'Tampilkan Lebih Banyak ($itemCountToShow dari $totalItems)',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textDark,
                                ),
                              ),
                            ),
                          );
                        }

                        final item = listSetoran[index];
                        final infoSampah = _ringkasanItemSetoran(item);

                        return GestureDetector(
                          onTap: () async {
                            await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => DetailSetoranScreen(setoran: item),
                              ),
                            );
                            if (mounted) _refreshData();
                          },
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      item.tglSetoran,
                                      style: const TextStyle(fontSize: 11, color: Colors.black45),
                                    ),
                                    _buildStatusBadge(item.status),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        item.nomorTransaksi,
                                        style: const TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.bold,
                                          color: AppColors.textDark,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      '+ Rp ${item.nilaiSetoran}',
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF4CAF50),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  infoSampah,
                                  style: const TextStyle(fontSize: 12, color: Colors.black87),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),

      // 4. BOTTOM NAVIGATION BAR
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: 2,
        onTap: (index) {
          if (index == 2) return;

          if (index == 0) {
            Navigator.pop(context);
          } else if (index == 1) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (context) => const PenarikanScreen()),
            );
          } else if (index == 3) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (context) => const RankingScreen()),
            );
          } else if (index == 4) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (context) => const ProfileScreen()),
            );
          }
        },
        type: BottomNavigationBarType.fixed,
        backgroundColor: const Color(0xFFF0F6F1),
        selectedItemColor: AppColors.textDark,
        unselectedItemColor: Colors.black45,
        selectedLabelStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
        unselectedLabelStyle: const TextStyle(fontSize: 11),
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            activeIcon: Icon(Icons.home_rounded),
            label: 'Beranda',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.description_outlined),
            activeIcon: Icon(Icons.description_rounded),
            label: 'Penarikan',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.pan_tool_outlined),
            activeIcon: Icon(Icons.pan_tool_rounded),
            label: 'Setoran',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.military_tech_outlined),
            activeIcon: Icon(Icons.military_tech_rounded),
            label: 'Ranking',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline_rounded),
            activeIcon: Icon(Icons.person_rounded),
            label: 'Profile',
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, int index) {
    bool isSelected = _selectedFilter == index;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            _selectedFilter = index;
            _visibleLimit = _pageSize;
          });
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: isSelected ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                color: AppColors.textDark,
              ),
            ),
          ),
        ),
      ),
    );
  }
}