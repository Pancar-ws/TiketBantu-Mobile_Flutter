/// Reusable Bahasa Indonesia inline form validators for TiketBantu forms.
class AppValidators {
  const AppValidators._();

  static final RegExp _emailPattern = RegExp(
    r'^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$',
  );

  static String? requiredName(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Nama lengkap wajib diisi.';
    }
    if (trimmed.length < 3) {
      return 'Nama lengkap minimal 3 karakter.';
    }
    return null;
  }

  static String? optionalNimNip(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return null;
    if (trimmed.length < 5) {
      return 'NIM/NIP minimal 5 karakter jika diisi.';
    }
    if (trimmed.length > 30) {
      return 'NIM/NIP maksimal 30 karakter.';
    }
    return null;
  }

  static String? requiredNimNip(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'NIM / NIP wajib diisi.';
    }
    if (trimmed.length < 5) {
      return 'NIM / NIP minimal 5 karakter.';
    }
    if (trimmed.length > 30) {
      return 'NIM / NIP maksimal 30 karakter.';
    }
    return null;
  }

  static String? email(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Email wajib diisi.';
    }
    if (!_emailPattern.hasMatch(trimmed)) {
      return 'Format email tidak valid.';
    }
    return null;
  }

  static String? password(String? value, {int minLength = 6}) {
    final raw = value ?? '';
    if (raw.isEmpty) {
      return 'Kata sandi wajib diisi.';
    }
    if (raw.length < minLength) {
      return 'Kata sandi minimal $minLength karakter.';
    }
    return null;
  }

  static String? confirmPassword(String? value, String originalPassword) {
    final raw = value ?? '';
    if (raw.isEmpty) {
      return 'Konfirmasi kata sandi wajib diisi.';
    }
    if (raw != originalPassword) {
      return 'Konfirmasi kata sandi tidak cocok.';
    }
    return null;
  }

  static String? ticketTitle(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Judul aduan wajib diisi.';
    }
    if (trimmed.length < 5) {
      return 'Judul aduan minimal 5 karakter.';
    }
    if (trimmed.length > 120) {
      return 'Judul aduan maksimal 120 karakter.';
    }
    return null;
  }

  static String? ticketDescription(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Deskripsi masalah wajib diisi.';
    }
    if (trimmed.length < 10) {
      return 'Deskripsi masalah minimal 10 karakter.';
    }
    if (trimmed.length > 1000) {
      return 'Deskripsi masalah maksimal 1000 karakter.';
    }
    return null;
  }

  static String? requiredLocation(String? value, String fieldLabel) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return '$fieldLabel wajib diisi.';
    }
    if (trimmed.length > 60) {
      return '$fieldLabel maksimal 60 karakter.';
    }
    return null;
  }
}
