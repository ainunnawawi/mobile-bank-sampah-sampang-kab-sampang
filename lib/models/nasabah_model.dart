class NasabahModel {
  final int id;
  final String nama;
  final String? email;
  final String? noTelp;
  final String? alamat;
  final String saldo;
  final String? fotoProfil;
  final bool isVerified;

  NasabahModel({
    required this.id,
    required this.nama,
    this.email,
    this.noTelp,
    this.alamat,
    required this.saldo,
    this.fotoProfil,
    this.isVerified = false,
  });

  static String? _normalizeFotoUrl(dynamic raw) {
    if (raw == null) return null;
    String value = raw.toString().trim();
    if (value.isEmpty || value.toLowerCase() == 'null') return null;

    if (value.startsWith('http://') || value.startsWith('https://')) {
      return value;
    }

    value = value.replaceFirst(RegExp(r'^/+'), '');
    if (value.startsWith('storage/')) {
      return 'http://187.77.112.45:4001/$value';
    }
    return 'http://187.77.112.45:4001/storage/$value';
  }

  factory NasabahModel.fromJson(Map<String, dynamic> json) {
    final bool verifiedStatus = json['is_verified'] == true ||
        json['is_verified'] == 1 ||
        json['email_verified_at'] != null;

    final dynamic rawFotoCandidate = json['foto_profil_url'] ??
        json['foto_profil'] ??
        json['avatar'];

    return NasabahModel(
      id: json['id'] ?? 0,
      nama: json['nama'] ?? '',
      email: json['email'],
      noTelp: json['no_telp'] ?? json['no_hp'],
      alamat: json['alamat'],
      fotoProfil: _normalizeFotoUrl(rawFotoCandidate),
      saldo: json['saldo']?.toString() ?? '0',
      isVerified: verifiedStatus,
    );
  }
}