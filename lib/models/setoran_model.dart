class SetoranDetailItem {
  final int id;
  final int? idJenisSampah;
  final String namaJenis;
  final String satuan;
  final double berat;
  final double hargaPerKg;
  final double subtotal;
  final String? tipeHarga;
  final String? namaEvent;

  SetoranDetailItem({
    required this.id,
    this.idJenisSampah,
    required this.namaJenis,
    required this.satuan,
    required this.berat,
    required this.hargaPerKg,
    required this.subtotal,
    this.tipeHarga,
    this.namaEvent,
  });

  static double _parseDouble(dynamic val) {
    if (val == null) return 0;
    return double.tryParse(val.toString().trim().replaceAll(',', '.')) ?? 0;
  }

  static int? _parseNullableInt(dynamic val) {
    if (val == null) return null;
    final parsed = int.tryParse(val.toString().trim());
    return (parsed != null && parsed > 0) ? parsed : null;
  }

  factory SetoranDetailItem.fromJson(Map<String, dynamic> json) {
    final jenisMap = json['jenis_sampah'] is Map
        ? Map<String, dynamic>.from(json['jenis_sampah'])
        : (json['jenisSampah'] is Map
            ? Map<String, dynamic>.from(json['jenisSampah'])
            : <String, dynamic>{});

    final namaJenis = (json['nama_jenis'] ??
            json['jenis_sampah_nama'] ??
            jenisMap['nama_jenis'] ??
            jenisMap['nama'] ??
            'Jenis Sampah')
        .toString();

    final satuanRaw = (json['satuan'] ?? jenisMap['satuan'] ?? 'kg').toString().trim();
    final satuan = satuanRaw.isEmpty ? 'kg' : satuanRaw;

    final berat = _parseDouble(
      json['berat'] ?? json['estimasi_berat'] ?? json['jumlah'] ?? 0,
    );

    final hargaPerKg = _parseDouble(
      json['harga_per_kg'] ??
          json['harga_satuan'] ??
          json['harga'] ??
          jenisMap['harga_per_kg'] ??
          0,
    );

    final rawSubtotal = _parseDouble(
      json['subtotal'] ?? json['total_harga'] ?? json['nilai'] ?? 0,
    );
    final subtotal = rawSubtotal > 0 ? rawSubtotal : (berat * hargaPerKg);

    final tipeHargaRaw = json['tipe_harga'] ?? jenisMap['tipe_harga'];
    final namaEventRaw = json['nama_event'] ?? jenisMap['nama_event'];

    return SetoranDetailItem(
      id: int.tryParse((json['id'] ?? 0).toString()) ?? 0,
      idJenisSampah: _parseNullableInt(
        json['id_jenis_sampah'] ?? json['jenis_sampah_id'] ?? jenisMap['id'],
      ),
      namaJenis: namaJenis,
      satuan: satuan,
      berat: berat,
      hargaPerKg: hargaPerKg,
      subtotal: subtotal,
      tipeHarga: tipeHargaRaw?.toString(),
      namaEvent: (namaEventRaw == null ||
              namaEventRaw.toString().trim().isEmpty ||
              namaEventRaw.toString().toLowerCase() == 'null')
          ? null
          : namaEventRaw.toString().trim(),
    );
  }
}

class SetoranModel {
  final int id;
  final String nomorTransaksi;
  final String tglSetoran;
  final String berat;
  final String hargaPerKg;
  final String nilaiSetoran;
  final String status;
  final String? keterangan;
  final String? fotoBukti;
  final List<SetoranDetailItem> details;

  SetoranModel({
    required this.id,
    required this.nomorTransaksi,
    required this.tglSetoran,
    required this.berat,
    required this.hargaPerKg,
    required this.nilaiSetoran,
    required this.status,
    this.keterangan,
    this.fotoBukti,
    this.details = const [],
  });

  static String? _resolveFotoUrl(dynamic raw) {
    if (raw == null) return null;
    final str = raw.toString().trim();
    if (str.isEmpty || str.toLowerCase() == 'null') return null;
    if (str.startsWith('http://') || str.startsWith('https://')) {
      return str;
    }
    final cleanedPath = str.startsWith('/') ? str.substring(1) : str;
    if (cleanedPath.startsWith('storage/')) {
      return 'http://187.77.112.45:4001/$cleanedPath';
    }
    return 'http://187.77.112.45:4001/storage/$cleanedPath';
  }

  factory SetoranModel.fromJson(Map<String, dynamic> json) {
    final rawDetails = json['details'] ??
        json['detail_setoran'] ??
        json['detailSetoran'] ??
        json['items'] ??
        [];

    final parsedDetails = rawDetails is List
        ? rawDetails
            .whereType()
            .map((e) => SetoranDetailItem.fromJson(Map<String, dynamic>.from(e)))
            .toList()
        : <SetoranDetailItem>[];

    final fotoRaw = json['foto_bukti_url'] ??
        json['foto_bukti'] ??
        json['bukti_foto'] ??
        json['foto'];

    return SetoranModel(
      id: int.tryParse((json['id'] ?? 0).toString()) ?? 0,
      nomorTransaksi: (json['nomor_transaksi'] ?? json['kode'] ?? '').toString(),
      tglSetoran: (json['tgl_setoran'] ??
              json['tanggal_setoran'] ??
              json['created_at'] ??
              '')
          .toString(),
      berat: (json['berat'] ?? json['total_berat'] ?? '0').toString(),
      hargaPerKg: (json['harga_per_kg'] ?? '0').toString(),
      nilaiSetoran: (json['nilai_setoran'] ??
              json['total_nilai'] ??
              json['total_harga'] ??
              '0')
          .toString(),
      status: (json['status'] ?? '').toString(),
      keterangan: json['keterangan']?.toString() ?? json['catatan']?.toString(),
      fotoBukti: _resolveFotoUrl(fotoRaw),
      details: parsedDetails,
    );
  }
}