/// Form validation utilities for the UKTA Blood Donation App
class Validators {
  // Prevent instantiation
  Validators._();

  /// Validates Turkish ID number (TC Kimlik No)
  /// Returns null if valid, error message if invalid
  static String? validateTC(String? value) {
    if (value == null || value.isEmpty) {
      return 'TC Kimlik No zorunludur';
    }

    // Remove spaces and trim
    final tc = value.replaceAll(' ', '').trim();

    // Must be 11 digits
    if (tc.length != 11) {
      return 'TC Kimlik No 11 haneli olmalıdır';
    }

    // Must be numeric
    if (!RegExp(r'^\d{11}$').hasMatch(tc)) {
      return 'TC Kimlik No sadece rakamlardan oluşmalıdır';
    }

    // First digit cannot be 0
    if (tc[0] == '0') {
      return 'TC Kimlik No 0 ile başlayamaz';
    }

    // Validate checksum (Turkish ID algorithm)
    try {
      final digits = tc.split('').map((e) => int.parse(e)).toList();
      
      // 10th digit check
      int sum1 = 0;
      int sum2 = 0;
      for (int i = 0; i < 9; i++) {
        if (i % 2 == 0) {
          sum1 += digits[i];
        } else {
          sum2 += digits[i];
        }
      }
      final digit10 = ((sum1 * 7) - sum2) % 10;
      
      // 11th digit check
      int sum3 = 0;
      for (int i = 0; i < 10; i++) {
        sum3 += digits[i];
      }
      final digit11 = sum3 % 10;
      
      if (digits[9] != digit10 || digits[10] != digit11) {
        return 'Geçersiz TC Kimlik No';
      }
    } catch (e) {
      return 'Geçersiz TC Kimlik No';
    }

    return null;
  }

  /// Validates name (first name or last name)
  static String? validateName(String? value) {
    if (value == null || value.isEmpty) {
      return 'İsim zorunludur';
    }

    final name = value.trim();

    if (name.length < 2) {
      return 'İsim en az 2 karakter olmalıdır';
    }

    if (name.length > 50) {
      return 'İsim en fazla 50 karakter olabilir';
    }

    // Only letters, spaces, and Turkish characters
    if (!RegExp(r'^[a-zA-ZğüşıöçĞÜŞİÖÇ\s]+$').hasMatch(name)) {
      return 'İsim sadece harflerden oluşmalıdır';
    }

    return null;
  }

  /// Validates Turkish phone number
  static String? validatePhone(String? value) {
    if (value == null || value.isEmpty) {
      return 'Telefon numarası zorunludur';
    }

    // Remove formatting characters
    final phone = value.replaceAll(RegExp(r'[\s\-\(\)]'), '');

    // Must start with 0 and be 11 digits, or start with +90 and be 13 digits
    if (!RegExp(r'^(0\d{10}|(\+90)\d{10})$').hasMatch(phone)) {
      return 'Geçerli bir telefon numarası giriniz (örn: 0555 123 45 67)';
    }

    // Check if starts with valid mobile prefix
    if (phone.startsWith('0')) {
      final prefix = phone.substring(1, 4);
      final validPrefixes = ['530', '531', '532', '533', '534', '535', '536', '537', '538', '539',
                             '540', '541', '542', '543', '544', '545', '546', '547', '548', '549',
                             '501', '505', '506', '507', '551', '552', '553', '554', '555', '556', '559'];
      if (!validPrefixes.contains(prefix)) {
        return 'Geçersiz telefon numarası';
      }
    }

    return null;
  }

  /// Validates email address
  static String? validateEmail(String? value) {
    if (value == null || value.isEmpty) {
      return 'E-posta adresi zorunludur';
    }

    final email = value.trim();

    // Standard email regex
    if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(email)) {
      return 'Geçerli bir e-posta adresi giriniz';
    }

    return null;
  }

  /// Validates password
  static String? validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Şifre zorunludur';
    }

    if (value.length < 6) {
      return 'Şifre en az 6 karakter olmalıdır';
    }

    if (value.length > 50) {
      return 'Şifre en fazla 50 karakter olabilir';
    }

    // Must contain at least one letter and one number
    if (!RegExp(r'^(?=.*[A-Za-z])(?=.*\d)').hasMatch(value)) {
      return 'Şifre en az bir harf ve bir rakam içermelidir';
    }

    return null;
  }

  /// Validates confirm password
  static String? validateConfirmPassword(String? value, String password) {
    if (value == null || value.isEmpty) {
      return 'Şifre tekrarı zorunludur';
    }

    if (value != password) {
      return 'Şifreler eşleşmiyor';
    }

    return null;
  }

  /// Validates birth date
  static String? validateBirthDate(String? value) {
    if (value == null || value.isEmpty) {
      return 'Doğum tarihi zorunludur';
    }

    try {
      final parts = value.split('.');
      if (parts.length != 3) {
        return 'Geçerli bir tarih giriniz (GG.AA.YYYY)';
      }

      final day = int.parse(parts[0]);
      final month = int.parse(parts[1]);
      final year = int.parse(parts[2]);

      final date = DateTime(year, month, day);
      final now = DateTime.now();

      // Check if date is valid
      if (date.year != year || date.month != month || date.day != day) {
        return 'Geçersiz tarih';
      }

      // Must be at least 18 years old
      final age = now.year - date.year;
      if (age < 18 || (age == 18 && now.month < date.month) ||
          (age == 18 && now.month == date.month && now.day < date.day)) {
        return 'Kan bağışı yapmak için en az 18 yaşında olmalısınız';
      }

      // Must be less than 120 years old
      if (age > 120) {
        return 'Geçersiz doğum tarihi';
      }

      return null;
    } catch (e) {
      return 'Geçerli bir tarih giriniz (GG.AA.YYYY)';
    }
  }

  /// Validates weight (in kg)
  static String? validateWeight(String? value) {
    if (value == null || value.isEmpty) {
      return 'Kilo zorunludur';
    }

    try {
      final weight = double.parse(value);

      if (weight < 50) {
        return 'Kan bağışı yapmak için en az 50 kg olmalısınız';
      }

      if (weight > 300) {
        return 'Geçersiz kilo değeri';
      }

      return null;
    } catch (e) {
      return 'Geçerli bir kilo giriniz';
    }
  }

  /// Validates height (in cm)
  static String? validateHeight(String? value) {
    if (value == null || value.isEmpty) {
      return 'Boy zorunludur';
    }

    try {
      final height = double.parse(value);

      if (height < 120) {
        return 'Geçersiz boy değeri';
      }

      if (height > 250) {
        return 'Geçersiz boy değeri';
      }

      return null;
    } catch (e) {
      return 'Geçerli bir boy giriniz';
    }
  }

  /// Validates address
  static String? validateAddress(String? value) {
    if (value == null || value.isEmpty) {
      return 'Adres zorunludur';
    }

    final address = value.trim();

    if (address.length < 10) {
      return 'Adres en az 10 karakter olmalıdır';
    }

    if (address.length > 200) {
      return 'Adres en fazla 200 karakter olabilir';
    }

    return null;
  }

  /// Validates blood type
  static String? validateBloodType(String? value) {
    if (value == null || value.isEmpty) {
      return 'Kan grubu zorunludur';
    }

    final validBloodTypes = ['A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', '0+', '0-'];
    if (!validBloodTypes.contains(value)) {
      return 'Geçersiz kan grubu';
    }

    return null;
  }

  /// Generic required field validator
  static String? validateRequired(String? value, String fieldName) {
    if (value == null || value.isEmpty) {
      return '$fieldName zorunludur';
    }
    return null;
  }

  /// Validates numeric input
  static String? validateNumeric(String? value, String fieldName) {
    if (value == null || value.isEmpty) {
      return '$fieldName zorunludur';
    }

    if (double.tryParse(value) == null) {
      return '$fieldName sayı olmalıdır';
    }

    return null;
  }
}
