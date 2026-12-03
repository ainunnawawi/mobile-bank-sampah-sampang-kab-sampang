import 'package:flutter/material.dart';
import '../../utils/app_colors.dart';
import '../../models/setoran_model.dart';

class DetailSetoranScreen extends StatelessWidget {
  final SetoranModel setoran;

  const DetailSetoranScreen({super.key, required this.setoran});

  String _formatRupiah(double amount) {
    final intVal = amount.round();
    final str = intVal.toString();
    final buffer = StringBuffer();
    for (int i = 0; i < str.length; i++) {
      if (i > 0 && (str.length - i) % 3 == 0) {
        buffer.write('.');
      }
      buffer.write(str[i]);
    }
    return 'Rp ${buffer.toString()}';
  }

  String _formatAngka(double val) {
    if (val == val.roundToDouble()) {
      return val.toInt().toString();
    }
    return val.toStringAsFixed(2).replaceAll(RegExp(r'0+$'), '').replaceAll(RegExp(r'\.$'), '');
  }

  @override
  Widget build(BuildContext context) {
    final hasDetails = setoran.details.isNotEmpty;
    final totalBeratDetails = setoran.details.fold<double>(
      0,
      (sum, item) => sum + item.berat,
    );
    final totalSubtotalDetails = setoran.details.fold<double>(
      0,
      (sum, item) => sum + item.subtotal,
    );

    final displayTotalNilai = totalSubtotalDetails > 0
        ? _formatRupiah(totalSubtotalDetails)
        : (setoran.nilaiSetoran.trim().startsWith('Rp')
            ? setoran.nilaiSetoran
            : 'Rp ${setoran.nilaiSetoran}');

    return Scaffold(
      backgroundColor: AppColors.primarySage,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: AppColors.textDark, size: 26),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Detail Setoran',
          style: TextStyle(
            color: AppColors.textDark,
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Icon Ilustrasi Tempat Sampah
              Center(
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: const BoxDecoration(
                    color: Color(0xFFD3EAC8),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.delete_sweep_rounded,
                    size: 50,
                    color: Color(0xFF388E3C),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Nomor Transaksi & Tanggal
              Text(
                setoran.nomorTransaksi.isEmpty ? 'Transaksi Setoran' : setoran.nomorTransaksi,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textDark,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                setoran.tglSetoran,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12, color: Colors.black54),
              ),
              const SizedBox(height: 10),

              // Badge Status
              Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFC8E6C9),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    setoran.status.isEmpty ? 'Selesai' : setoran.status,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF2E7D32),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 24),

              // Rincian Item Setoran (Multi-item atau Fallback Single Row)
              const Text(
                'Rincian Jenis Sampah',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textDark,
                ),
              ),
              const SizedBox(height: 10),

              if (hasDetails)
                ...setoran.details.asMap().entries.map((entry) {
                  final idx = entry.key;
                  final d = entry.value;
                  final eventBadge = (d.tipeHarga?.toLowerCase() == 'event')
                      ? (d.namaEvent != null && d.namaEvent!.isNotEmpty
                          ? ' • ${d.namaEvent}'
                          : ' • Event')
                      : '';

                  return Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE8EFE6),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                '${idx + 1}. ${d.namaJenis}$eventBadge',
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textDark,
                                ),
                              ),
                            ),
                            Text(
                              _formatRupiah(d.subtotal),
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF2E7D32),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${_formatAngka(d.berat)} ${d.satuan} × ${_formatRupiah(d.hargaPerKg)}/${d.satuan}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.black87,
                          ),
                        ),
                      ],
                    ),
                  );
                })
              else ...[
                _buildDetailRow(
                  'Berat',
                  '${setoran.berat} kg',
                ),
                _buildDetailRow(
                  'Harga / kg',
                  setoran.hargaPerKg.trim().startsWith('Rp')
                      ? setoran.hargaPerKg
                      : 'Rp ${setoran.hargaPerKg}',
                ),
              ],

              _buildDetailRow(
                'Total Berat',
                hasDetails ? '${_formatAngka(totalBeratDetails)} kg' : '${setoran.berat} kg',
              ),
              _buildDetailRow('Total Nilai', displayTotalNilai),

              const SizedBox(height: 8),

              // Catatan Opsional
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF5F7F5),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Catatan',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.black87,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        setoran.keterangan == null || setoran.keterangan!.trim().isEmpty
                            ? '-'
                            : setoran.keterangan!.trim(),
                        textAlign: TextAlign.right,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textDark,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Preview Foto Bukti Setoran
              const SizedBox(height: 18),
              const Text(
                'Foto Bukti Setoran',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textDark,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                height: 190,
                decoration: BoxDecoration(
                  color: const Color(0xFFF5F7F5),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.primarySage.withValues(alpha: 0.35)),
                ),
                child: (setoran.fotoBukti != null && setoran.fotoBukti!.isNotEmpty)
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(15),
                        child: Image.network(
                          setoran.fotoBukti!,
                          fit: BoxFit.cover,
                          width: double.infinity,
                          loadingBuilder: (context, child, progress) {
                            if (progress == null) return child;
                            return const Center(
                              child: CircularProgressIndicator(color: AppColors.primarySage),
                            );
                          },
                          errorBuilder: (context, error, stackTrace) {
                            return Center(
                              child: Padding(
                                padding: const EdgeInsets.all(14),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(Icons.broken_image_outlined, color: Colors.black45, size: 34),
                                    const SizedBox(height: 6),
                                    const Text(
                                      'Foto bukti belum dapat dimuat dari server',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(fontSize: 12, color: Colors.black54),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      setoran.fotoBukti!,
                                      textAlign: TextAlign.center,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontSize: 10, color: Colors.black45),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      )
                    : const Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.image_not_supported_outlined, color: Colors.black38, size: 32),
                            SizedBox(height: 6),
                            Text(
                              'Tidak ada foto bukti dilampirkan',
                              style: TextStyle(fontSize: 12, color: Colors.black45),
                            ),
                          ],
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFE8EFE6),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 13, color: Colors.black87, fontWeight: FontWeight.w500),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.textDark),
            ),
          ),
        ],
      ),
    );
  }
}