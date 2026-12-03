import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import '../../utils/app_colors.dart';
import '../../services/api_service.dart';

class _SetoranDraftItem {
  int? idJenisSampah;
  final TextEditingController beratController = TextEditingController();

  void dispose() {
    beratController.dispose();
  }
}

class AjukanSetoranScreen extends StatefulWidget {
  const AjukanSetoranScreen({super.key});

  @override
  State<AjukanSetoranScreen> createState() => _AjukanSetoranScreenState();
}

class _AjukanSetoranScreenState extends State<AjukanSetoranScreen> {
  final _formKey = GlobalKey<FormState>();
  final _catatanController = TextEditingController();

  bool _isLoading = false;
  bool _isLoadingJenis = true;
  String? _jenisErrorMessage;

  List<Map<String, dynamic>> _jenisSampahList = [];
  final List<_SetoranDraftItem> _items = [_SetoranDraftItem()];

  final ImagePicker _picker = ImagePicker();
  XFile? _selectedFoto;
  Uint8List? _selectedFotoBytes;

  @override
  void initState() {
    super.initState();
    _loadJenisSampah();
    _attachBeratListeners();
  }

  void _attachBeratListeners() {
    for (final item in _items) {
      item.beratController.removeListener(_onFormChanged);
      item.beratController.addListener(_onFormChanged);
    }
  }

  void _onFormChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _loadJenisSampah() async {
    setState(() {
      _isLoadingJenis = true;
      _jenisErrorMessage = null;
    });

    try {
      final res = await ApiService.getJenisSampahWithStatus();
      if (!mounted) return;

      final list = List<Map<String, dynamic>>.from(res['data'] ?? []);
      final validIds = list.map((e) => e['id'] as int).toSet();

      setState(() {
        _jenisSampahList = list;
        _jenisErrorMessage = (res['success'] == true && list.isNotEmpty)
            ? null
            : (res['message'] ?? 'Daftar jenis sampah dari server belum termuat.')
                .toString();

        for (final row in _items) {
          if (row.idJenisSampah == null || !validIds.contains(row.idJenisSampah)) {
            row.idJenisSampah = list.isNotEmpty ? list.first['id'] as int : null;
          }
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _jenisErrorMessage = 'Error memuat jenis sampah: $e';
      });
    } finally {
      if (mounted) {
        setState(() => _isLoadingJenis = false);
      }
    }
  }

  @override
  void dispose() {
    _catatanController.dispose();
    for (final item in _items) {
      item.dispose();
    }
    super.dispose();
  }

  void _tambahBarisSampah() {
    if (_isLoading) return;
    final newItem = _SetoranDraftItem();
    if (_jenisSampahList.isNotEmpty) {
      newItem.idJenisSampah = _jenisSampahList.first['id'] as int;
    }
    newItem.beratController.addListener(_onFormChanged);
    setState(() {
      _items.add(newItem);
    });
  }

  void _hapusBarisSampah(int index) {
    if (_isLoading || _items.length <= 1) return;
    final removed = _items.removeAt(index);
    removed.dispose();
    setState(() {});
  }

  double _parseBerat(String raw) {
    final cleaned = raw.trim().replaceAll(',', '.');
    return double.tryParse(cleaned) ?? 0;
  }

  double _hargaPerKg(int? idJenis) {
    if (idJenis == null) return 0;
    for (final j in _jenisSampahList) {
      if (j['id'] == idJenis) {
        return (j['harga_per_kg'] as num?)?.toDouble() ?? 0;
      }
    }
    return 0;
  }

  String _satuanJenis(int? idJenis) {
    if (idJenis == null) return 'kg';
    for (final j in _jenisSampahList) {
      if (j['id'] == idJenis) {
        final s = (j['satuan'] ?? 'kg').toString().trim();
        return s.isEmpty ? 'kg' : s;
      }
    }
    return 'kg';
  }

  double _hitungEstimasiTotalSaldo() {
    double total = 0;
    for (final item in _items) {
      final berat = _parseBerat(item.beratController.text);
      final harga = _hargaPerKg(item.idJenisSampah);
      if (berat > 0 && harga > 0) {
        total += berat * harga;
      }
    }
    return total;
  }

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

  void _showFotoPickerOptions() {
    if (_isLoading) return;
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (modalContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Upload Foto Bukti Sampah',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                const SizedBox(height: 12),
                ListTile(
                  leading: const Icon(Icons.camera_alt_rounded, color: AppColors.primarySage),
                  title: const Text('Ambil Foto dari Kamera'),
                  onTap: () {
                    Navigator.pop(modalContext);
                    _pickFotoSampah(ImageSource.camera);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.photo_library_rounded, color: AppColors.primarySage),
                  title: const Text('Pilih dari Galeri'),
                  onTap: () {
                    Navigator.pop(modalContext);
                    _pickFotoSampah(ImageSource.gallery);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _pickFotoSampah(ImageSource source) async {
    try {
      final XFile? picked = await _picker.pickImage(
        source: source,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 80,
      );
      if (picked == null || !mounted) return;
      final bytes = await picked.readAsBytes();
      if (!mounted) return;
      setState(() {
        _selectedFoto = picked;
        _selectedFotoBytes = bytes;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mengambil foto: $e'), backgroundColor: Colors.red),
      );
    }
  }

  Future<void> _kirimPengajuanSetoran() async {
    if (_isLoading) return;
    if (!_formKey.currentState!.validate()) return;

    final List<Map<String, dynamic>> payloadDetails = [];
    for (int i = 0; i < _items.length; i++) {
      final row = _items[i];
      final berat = _parseBerat(row.beratController.text);
      if (row.idJenisSampah == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Pilih jenis sampah pada baris ke-${i + 1}!'),
            backgroundColor: Colors.orange,
          ),
        );
        return;
      }
      if (berat <= 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Berat sampah baris ke-${i + 1} harus lebih dari 0!'),
            backgroundColor: Colors.orange,
          ),
        );
        return;
      }
      payloadDetails.add({
        'id_jenis_sampah': row.idJenisSampah,
        'berat': berat,
      });
    }

    setState(() => _isLoading = true);

    print('DEBUG FOTO SEBELUM KIRIM: ${_selectedFoto?.path}');
    print('DEBUG FOTO NAME: ${_selectedFoto?.name}');

    try {
      final result = await ApiService.ajukanSetoranMulti(
        details: payloadDetails,
        catatan: _catatanController.text.trim(),
        fotoBukti: _selectedFoto,
      );

      if (!mounted) return;
      setState(() => _isLoading = false);

      final bool isSuccess = result['success'] == true;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            (result['message'] ??
                    (isSuccess
                        ? 'Pengajuan setoran berhasil dikirim!'
                        : 'Gagal mengirim pengajuan setoran'))
                .toString(),
          ),
          backgroundColor: isSuccess ? Colors.green : Colors.red,
        ),
      );

      if (isSuccess) {
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Terjadi kesalahan: $e'), backgroundColor: Colors.red),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final estimasiTotal = _hitungEstimasiTotalSaldo();

    return Scaffold(
      backgroundColor: AppColors.backgroundPage,
      appBar: AppBar(
        backgroundColor: AppColors.primarySage,
        elevation: 0,
        title: const Text(
          'Ajukan Setoran Sampah',
          style: TextStyle(color: AppColors.textDark, fontWeight: FontWeight.bold),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: AppColors.textDark),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Banner Info
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.primarySage.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.info_outline_rounded, color: AppColors.primarySage, size: 24),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Bisa input lebih dari satu jenis sampah. Harga mengikuti database dan saldo masuk setelah disetujui petugas.',
                        style: TextStyle(fontSize: 12, color: AppColors.textDark, height: 1.35),
                      ),
                    ),
                  ],
                ),
              ),

              if (!_isLoadingJenis && _jenisSampahList.isEmpty) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.orange.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          _jenisErrorMessage ?? 'Daftar jenis sampah dari server belum termuat.',
                          style: const TextStyle(fontSize: 12, color: AppColors.textDark),
                        ),
                      ),
                      TextButton(
                        onPressed: _loadJenisSampah,
                        child: const Text('Muat Ulang'),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 18),

              // Daftar Item Jenis Sampah & Berat
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Rincian Jenis & Berat Sampah',
                    style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.textDark, fontSize: 14),
                  ),
                  TextButton.icon(
                    onPressed: (_isLoading || _jenisSampahList.isEmpty) ? null : _tambahBarisSampah,
                    icon: const Icon(Icons.add_circle_outline_rounded, size: 18),
                    label: const Text('Tambah Jenis'),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              ...List.generate(_items.length, (index) {
                final item = _items[index];
                final satuan = _satuanJenis(item.idJenisSampah);
                final subtotal = _parseBerat(item.beratController.text) * _hargaPerKg(item.idJenisSampah);

                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Jenis Sampah #${index + 1}',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                          ),
                          if (_items.length > 1)
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              icon: const Icon(Icons.delete_outline_rounded, color: Colors.red, size: 20),
                              onPressed: _isLoading ? null : () => _hapusBarisSampah(index),
                            ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      DropdownButtonFormField<int>(
                        value: item.idJenisSampah,
                        isExpanded: true,
                        hint: Text(_isLoadingJenis ? 'Memuat jenis sampah...' : 'Pilih Jenis Sampah'),
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: const Color(0xFFF7F9F7),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: BorderSide.none,
                          ),
                        ),
                        items: _jenisSampahList.map((j) {
                          final id = j['id'] as int;
                          final namaJenis = (j['nama_jenis'] ?? '').toString();
                          final satuanItem = (j['satuan'] ?? 'kg').toString();
                          final harga = (j['harga_per_kg'] as num?)?.toDouble() ?? 0;
                          final tipeHarga = (j['tipe_harga'] ?? 'normal').toString();
                          final namaEvent = j['nama_event']?.toString();

                          String suffixLabel = '';
                          if (tipeHarga.toLowerCase() == 'event') {
                            suffixLabel = (namaEvent != null && namaEvent.isNotEmpty)
                                ? ' • $namaEvent'
                                : ' • EVENT';
                          }

                          return DropdownMenuItem<int>(
                            value: id,
                            child: Text(
                              '$namaJenis (${_formatRupiah(harga)}/$satuanItem$suffixLabel)',
                              style: const TextStyle(fontSize: 13),
                              overflow: TextOverflow.ellipsis,
                            ),
                          );
                        }).toList(),
                        onChanged: (_isLoading || _jenisSampahList.isEmpty)
                            ? null
                            : (val) => setState(() => item.idJenisSampah = val),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: item.beratController,
                              enabled: !_isLoading,
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              inputFormatters: [
                                FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                              ],
                              validator: (val) =>
                                  val == null || val.trim().isEmpty ? 'Wajib isi berat' : null,
                              decoration: InputDecoration(
                                labelText: 'Berat ($satuan)',
                                hintText: 'Contoh: 2.5',
                                suffixText: satuan,
                                filled: true,
                                fillColor: const Color(0xFFF7F9F7),
                                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                  borderSide: BorderSide.none,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              const Text('Perkiraan', style: TextStyle(fontSize: 11, color: Colors.black54)),
                              Text(
                                _formatRupiah(subtotal),
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF2E7D32),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              }),

              // Ringkasan Otomatis Total Perkiraan Saldo (Menunggu Persetujuan)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFEDF7EF),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.primarySage.withValues(alpha: 0.4)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Expanded(
                          child: Text(
                            'Perkiraan Saldo Masuk',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textDark,
                            ),
                          ),
                        ),
                        Text(
                          _formatRupiah(estimasiTotal),
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF2E7D32),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Menunggu persetujuan & penimbangan petugas sebelum masuk ke saldo aktif.',
                      style: TextStyle(fontSize: 11.5, color: Colors.black54),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 18),

              // Foto Bukti Sampah
              const Text(
                'Foto Bukti Sampah (opsional)',
                style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.textDark, fontSize: 14),
              ),
              const SizedBox(height: 8),
              GestureDetector(
                onTap: _showFotoPickerOptions,
                child: Container(
                  height: 155,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.primarySage.withValues(alpha: 0.4)),
                  ),
                  child: _selectedFotoBytes != null
                      ? Stack(
                          fit: StackFit.expand,
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(13),
                              child: Image.memory(_selectedFotoBytes!, fit: BoxFit.cover),
                            ),
                            Positioned(
                              top: 8,
                              right: 8,
                              child: GestureDetector(
                                onTap: _isLoading
                                    ? null
                                    : () => setState(() {
                                          _selectedFoto = null;
                                          _selectedFotoBytes = null;
                                        }),
                                child: Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: const BoxDecoration(
                                    color: Colors.black54,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(Icons.close_rounded, color: Colors.white, size: 18),
                                ),
                              ),
                            ),
                          ],
                        )
                      : const Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.add_a_photo_rounded, size: 36, color: AppColors.primarySage),
                            SizedBox(height: 6),
                            Text(
                              'Ketuk untuk ambil foto atau pilih dari galeri',
                              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                ),
              ),

              const SizedBox(height: 18),

              // Catatan
              const Text(
                'Catatan Tambahan (opsional)',
                style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.textDark, fontSize: 14),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _catatanController,
                enabled: !_isLoading,
                maxLines: 2,
                decoration: InputDecoration(
                  hintText: 'Contoh: Sudah dipilah dan dibersihkan',
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: const EdgeInsets.all(14),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),

              const SizedBox(height: 26),

              // Tombol Kirim
              SizedBox(
                height: 48,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _kirimPengajuanSetoran,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primarySage,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    elevation: 0,
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                        )
                      : const Text(
                          'Kirim Pengajuan Setoran',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}