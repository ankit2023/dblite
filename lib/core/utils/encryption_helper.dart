import 'dart:typed_data';
import 'package:encrypt/encrypt.dart' as enc;

/// Secure encryption helper for database credentials and passwords.
/// Uses AES-256 (CBC mode) with PKCS7 padding and produces clean,
/// URL-safe hex strings prefixed with `enc_`.
class EncryptionHelper {
  EncryptionHelper._();

  static const String prefix = 'enc_';

  // 256-bit AES key (32 bytes)
  static final enc.Key _key = enc.Key.fromUtf8(
    'dblite_secure_db_key_2026_pass!!',
  );

  // 128-bit Initialization Vector (16 bytes)
  static final enc.IV _iv = enc.IV.fromUtf8('dblite_iv_secure');

  static final enc.Encrypter _encrypter = enc.Encrypter(
    enc.AES(_key, mode: enc.AESMode.cbc),
  );

  /// Checks if a string is already encrypted.
  static bool isEncrypted(String? text) {
    if (text == null || text.isEmpty) return false;
    return text.startsWith(prefix);
  }

  /// Encrypts plaintext password into an encrypted hex representation.
  static String encrypt(String plainText) {
    if (plainText.isEmpty) return '';
    if (isEncrypted(plainText)) return plainText;

    final encrypted = _encrypter.encrypt(plainText, iv: _iv);
    final hexString = encrypted.bytes
        .map((b) => b.toRadixString(16).padLeft(2, '0'))
        .join();
    return '$prefix$hexString';
  }

  /// Decrypts an encrypted hex string back into the original plaintext.
  /// If [cipherText] is not encrypted or cannot be decrypted, returns it safely.
  static String decrypt(String cipherText) {
    if (cipherText.isEmpty) return '';
    if (!isEncrypted(cipherText)) return cipherText;

    try {
      final hexString = cipherText.substring(prefix.length);
      final bytes = <int>[];
      for (int i = 0; i < hexString.length; i += 2) {
        bytes.add(int.parse(hexString.substring(i, i + 2), radix: 16));
      }
      return _encrypter.decrypt(
        enc.Encrypted(Uint8List.fromList(bytes)),
        iv: _iv,
      );
    } catch (_) {
      // If decryption fails (e.g. malformed or invalid key), return input as fallback
      return cipherText;
    }
  }

  /// Encrypts the password embedded in a Connection URI (e.g., PostgreSQL, MySQL, MongoDB).
  ///
  /// Example:
  /// `postgresql://postgres:secret@localhost:5432/db`
  /// -> `postgresql://postgres:enc_xxx@localhost:5432/db`
  static String encryptUri(String uriString) {
    if (uriString.isEmpty) return uriString;
    final uri = Uri.tryParse(uriString);
    if (uri == null || uri.userInfo.isEmpty) return uriString;

    final parts = uri.userInfo.split(':');
    if (parts.length < 2) return uriString;

    final user = parts.first;
    final rawPassword = parts.sublist(1).join(':');
    if (isEncrypted(rawPassword)) return uriString;

    final encPass = encrypt(rawPassword);
    final newUserInfo = '$user:$encPass';

    return uri.replace(userInfo: newUserInfo).toString();
  }

  /// Decrypts the password embedded in a stored Connection URI.
  ///
  /// Example:
  /// `postgresql://postgres:enc_xxx@localhost:5432/db`
  /// -> `postgresql://postgres:secret@localhost:5432/db`
  static String decryptUri(String uriString) {
    if (uriString.isEmpty) return uriString;
    final uri = Uri.tryParse(uriString);
    if (uri == null || uri.userInfo.isEmpty) return uriString;

    final parts = uri.userInfo.split(':');
    if (parts.length < 2) return uriString;

    final user = parts.first;
    final rawPassword = parts.sublist(1).join(':');
    if (!isEncrypted(rawPassword)) return uriString;

    final decPass = decrypt(rawPassword);
    final newUserInfo = '$user:$decPass';

    return uri.replace(userInfo: newUserInfo).toString();
  }

  /// Masks password in a URI for safe UI display.
  ///
  /// Example:
  /// `postgresql://postgres:enc_xxx@localhost:5432/db`
  /// -> `postgresql://postgres:••••••••@localhost:5432/db`
  static String maskUri(String uriString) {
    if (uriString.isEmpty) return uriString;
    final uri = Uri.tryParse(uriString);
    if (uri == null || uri.userInfo.isEmpty) return uriString;

    final parts = uri.userInfo.split(':');
    if (parts.length < 2) return uriString;

    final user = parts.first;
    return uri.replace(userInfo: '$user:••••••••').toString();
  }
}
