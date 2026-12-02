import 'dart:convert';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

/// Byte-compatible port of Kotlin `BackupEnvelopePayload` (`MOGLOG_ENC_V1`).
class BackupEnvelopePayload {
  static const String formatMagic = 'MOGLOG_ENC_V1';
  static const int currentSchemaVersion = 1;
  static const String kdfAlgo = 'PBKDF2WithHmacSHA256';
  static const int defaultIterations = 600000;

  final String format;
  final int schemaVersion;
  final String kdf;
  final int kdfIterations;
  final String salt;
  final String iv;
  final String ciphertext;
  final String uid;
  final int createdAt;

  BackupEnvelopePayload({
    this.format = formatMagic,
    this.schemaVersion = currentSchemaVersion,
    this.kdf = kdfAlgo,
    this.kdfIterations = defaultIterations,
    required this.salt,
    required this.iv,
    required this.ciphertext,
    this.uid = 'local',
    int? createdAt,
  }) : createdAt = createdAt ?? DateTime.now().millisecondsSinceEpoch;

  BackupEnvelopePayload copyWith({
    String? format,
    int? schemaVersion,
    String? kdf,
    int? kdfIterations,
    String? salt,
    String? iv,
    String? ciphertext,
    String? uid,
    int? createdAt,
  }) {
    return BackupEnvelopePayload(
      format: format ?? this.format,
      schemaVersion: schemaVersion ?? this.schemaVersion,
      kdf: kdf ?? this.kdf,
      kdfIterations: kdfIterations ?? this.kdfIterations,
      salt: salt ?? this.salt,
      iv: iv ?? this.iv,
      ciphertext: ciphertext ?? this.ciphertext,
      uid: uid ?? this.uid,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'format': format,
        'schemaVersion': schemaVersion,
        'kdf': kdf,
        'kdfIterations': kdfIterations,
        'salt': salt,
        'iv': iv,
        'ciphertext': ciphertext,
        'uid': uid,
        'createdAt': createdAt,
      };

  factory BackupEnvelopePayload.fromJson(Map<String, dynamic> json) {
    return BackupEnvelopePayload(
      format: (json['format'] as String?) ?? '',
      schemaVersion:
          (json['schemaVersion'] as num?)?.toInt() ?? currentSchemaVersion,
      kdf: (json['kdf'] as String?) ?? kdfAlgo,
      kdfIterations:
          (json['kdfIterations'] as num?)?.toInt() ?? defaultIterations,
      salt: (json['salt'] as String?) ?? '',
      iv: (json['iv'] as String?) ?? '',
      ciphertext: (json['ciphertext'] as String?) ?? '',
      uid: (json['uid'] as String?) ?? 'local',
      createdAt: (json['createdAt'] as num?)?.toInt() ??
          DateTime.now().millisecondsSinceEpoch,
    );
  }
}

class BackupDecryptionException implements Exception {
  final String message;
  const BackupDecryptionException(this.message);
  @override
  String toString() => 'BackupDecryptionException: $message';
}

/// Versioned client-side encryption envelope 100% byte-compatible with Kotlin
/// `BackupCryptoEnvelope.kt`:
/// - KDF: PBKDF2WithHmacSHA256, 600,000 iterations, 16-byte salt, 256-bit key
/// - Cipher: AES/GCM/NoPadding, 12-byte IV, 128-bit auth tag appended to ciphertext
/// - AAD: UTF-8 bytes of `"moglog-backup:v<schemaVersion>:uid=<uid>"`
class BackupCryptoEnvelope {
  static const int _saltBytes = 16;
  static const int _ivBytes = 12;
  static const int _keyBits = 256;
  static const int _gcmTagBytes = 16;
  static const int _minKdfIterations = 10000;
  static const int _maxKdfIterations = 2000000;

  static Future<BackupEnvelopePayload> encrypt({
    required String plaintextJson,
    required String passphrase,
    String uid = 'local',
    int schemaVersion = BackupEnvelopePayload.currentSchemaVersion,
    int iterations = BackupEnvelopePayload.defaultIterations,
    Uint8List? fixedSaltForTesting,
    Uint8List? fixedIvForTesting,
    bool runInIsolate = true,
  }) async {
    if (passphrase.trim().isEmpty) {
      throw ArgumentError('Passphrase must not be blank');
    }

    Future<BackupEnvelopePayload> work() => _encryptSyncOrAsync(
          plaintextJson: plaintextJson,
          passphrase: passphrase,
          uid: uid,
          schemaVersion: schemaVersion,
          iterations: iterations,
          fixedSalt: fixedSaltForTesting,
          fixedIv: fixedIvForTesting,
        );

    if (runInIsolate) {
      return Isolate.run(work);
    }
    return work();
  }

  static Future<String> decrypt({
    required BackupEnvelopePayload envelope,
    required String passphrase,
    String? expectedUid,
    bool runInIsolate = true,
  }) async {
    if (passphrase.trim().isEmpty) {
      throw ArgumentError('Passphrase required to decrypt backup');
    }

    Future<String> work() => _decryptSyncOrAsync(
          envelope: envelope,
          passphrase: passphrase,
          expectedUid: expectedUid,
        );

    if (runInIsolate) {
      return Isolate.run(work);
    }
    return work();
  }

  static Future<BackupEnvelopePayload> _encryptSyncOrAsync({
    required String plaintextJson,
    required String passphrase,
    required String uid,
    required int schemaVersion,
    required int iterations,
    Uint8List? fixedSalt,
    Uint8List? fixedIv,
  }) async {
    if (iterations < _minKdfIterations || iterations > _maxKdfIterations) {
      throw ArgumentError(
        'KDF iterations must be between $_minKdfIterations and $_maxKdfIterations',
      );
    }
    final rng = Random.secure();
    final salt = fixedSalt ??
        Uint8List.fromList(List<int>.generate(_saltBytes, (_) => rng.nextInt(256)));
    final iv = fixedIv ??
        Uint8List.fromList(List<int>.generate(_ivBytes, (_) => rng.nextInt(256)));

    final secretKey = await _deriveKey(passphrase, salt, iterations);
    final cipher = AesGcm.with256bits();
    final aad = buildAad(uid, schemaVersion);
    final plaintextBytes = utf8.encode(plaintextJson);

    final box = await cipher.encrypt(
      plaintextBytes,
      secretKey: secretKey,
      nonce: iv,
      aad: aad,
    );

    // Match Java JCE `AES/GCM/NoPadding` output format: ciphertext || 16-byte MAC tag
    final combined = Uint8List(box.cipherText.length + box.mac.bytes.length);
    combined.setRange(0, box.cipherText.length, box.cipherText);
    combined.setRange(box.cipherText.length, combined.length, box.mac.bytes);

    return BackupEnvelopePayload(
      schemaVersion: schemaVersion,
      kdfIterations: iterations,
      salt: base64.encode(salt),
      iv: base64.encode(iv),
      ciphertext: base64.encode(combined),
      uid: uid,
    );
  }

  static Future<String> _decryptSyncOrAsync({
    required BackupEnvelopePayload envelope,
    required String passphrase,
    String? expectedUid,
  }) async {
    if (envelope.format != BackupEnvelopePayload.formatMagic ||
        envelope.kdf != BackupEnvelopePayload.kdfAlgo) {
      throw const BackupDecryptionException(
        'Unsupported backup envelope format or KDF.',
      );
    }
    if (envelope.kdfIterations < _minKdfIterations ||
        envelope.kdfIterations > _maxKdfIterations) {
      throw const BackupDecryptionException(
        'Backup KDF iteration count is outside allowed security bounds.',
      );
    }

    final uidForAad = expectedUid ?? envelope.uid;
    final Uint8List salt;
    final Uint8List iv;
    final Uint8List combined;
    try {
      salt = base64.decode(envelope.salt);
      iv = base64.decode(envelope.iv);
      combined = base64.decode(envelope.ciphertext);
    } catch (_) {
      throw const BackupDecryptionException('Malformed Base64 in backup envelope.');
    }

    if (salt.length != _saltBytes) {
      throw const BackupDecryptionException('Invalid salt length in backup envelope.');
    }
    if (iv.length != _ivBytes) {
      throw const BackupDecryptionException('Invalid IV length in backup envelope.');
    }
    if (combined.length < _gcmTagBytes) {
      throw const BackupDecryptionException('Ciphertext too short');
    }

    final cipherText = combined.sublist(0, combined.length - _gcmTagBytes);
    final macBytes = combined.sublist(combined.length - _gcmTagBytes);
    final iterations = envelope.kdfIterations;

    final secretKey = await _deriveKey(passphrase, salt, iterations);
    final cipher = AesGcm.with256bits();
    final aad = buildAad(uidForAad, envelope.schemaVersion);

    try {
      final box = SecretBox(cipherText, nonce: iv, mac: Mac(macBytes));
      final decrypted = await cipher.decrypt(
        box,
        secretKey: secretKey,
        aad: aad,
      );
      return utf8.decode(decrypted);
    } on SecretBoxAuthenticationError {
      throw const BackupDecryptionException(
        'Authentication failed: wrong passphrase, tampered ciphertext, or mismatched UID.',
      );
    } catch (e) {
      throw BackupDecryptionException(e.toString());
    }
  }

  static Future<SecretKey> _deriveKey(
    String passphrase,
    List<int> salt,
    int iterations,
  ) async {
    final pbkdf2 = Pbkdf2(
      macAlgorithm: Hmac.sha256(),
      iterations: iterations,
      bits: _keyBits,
    );
    return pbkdf2.deriveKeyFromPassword(
      password: passphrase,
      nonce: salt,
    );
  }

  static List<int> buildAad(String uid, int schemaVersion) {
    return utf8.encode('moglog-backup:v$schemaVersion:uid=$uid');
  }

  static String serializeEnvelope(BackupEnvelopePayload envelope) {
    return jsonEncode(envelope.toJson());
  }

  static const String tmdbEnvelopeFormat = 'MOGLOG_TMDB_V1';
  static const int tmdbEnvelopeIterations = 100000;

  static Future<String> encryptTmdbEnvelope({
    required String apiKey,
    required String uid,
  }) async {
    final clean = apiKey.trim();
    if (clean.isEmpty) {
      throw ArgumentError('API key must not be blank');
    }
    final rng = Random.secure();
    final salt = List<int>.generate(_saltBytes, (_) => rng.nextInt(256));
    final iv = List<int>.generate(_ivBytes, (_) => rng.nextInt(256));
    final secretKey = await _deriveKey(
      'moglog-account-secret:v1:$uid',
      salt,
      tmdbEnvelopeIterations,
    );
    final cipher = AesGcm.with256bits();
    final aad = utf8.encode('moglog-tmdb:v1:uid=$uid');
    final box = await cipher.encrypt(
      utf8.encode(clean),
      secretKey: secretKey,
      nonce: iv,
      aad: aad,
    );
    final combined = <int>[...box.cipherText, ...box.mac.bytes];
    return jsonEncode({
      'format': tmdbEnvelopeFormat,
      'kdf': BackupEnvelopePayload.kdfAlgo,
      'kdfIterations': tmdbEnvelopeIterations,
      'salt': base64Encode(salt),
      'iv': base64Encode(iv),
      'ciphertext': base64Encode(combined),
      'uid': uid,
    });
  }

  static Future<String?> decryptTmdbEnvelope({
    required String serialized,
    required String uid,
  }) async {
    try {
      final decoded = jsonDecode(serialized);
      if (decoded is! Map<String, dynamic>) return null;
      if (decoded['format'] != tmdbEnvelopeFormat || decoded['uid'] != uid) {
        return null;
      }
      final iterations =
          (decoded['kdfIterations'] as num?)?.toInt() ?? tmdbEnvelopeIterations;
      if (iterations < 10000 || iterations > 1000000) return null;
      final salt = base64Decode(decoded['salt'] as String? ?? '');
      final iv = base64Decode(decoded['iv'] as String? ?? '');
      final combined = base64Decode(decoded['ciphertext'] as String? ?? '');
      const tagBytes = 16;
      if (combined.length <= tagBytes) return null;
      final cipherText = combined.sublist(0, combined.length - tagBytes);
      final macBytes = combined.sublist(combined.length - tagBytes);
      final secretKey = await _deriveKey(
        'moglog-account-secret:v1:$uid',
        salt,
        iterations,
      );
      final cipher = AesGcm.with256bits();
      final aad = utf8.encode('moglog-tmdb:v1:uid=$uid');
      final box = SecretBox(cipherText, nonce: iv, mac: Mac(macBytes));
      final plainBytes = await cipher.decrypt(
        box,
        secretKey: secretKey,
        aad: aad,
      );
      final plain = utf8.decode(plainBytes).trim();
      return plain.isNotEmpty ? plain : null;
    } catch (_) {
      return null;
    }
  }

  static bool isValidTmdbCredential(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return false;
    if (trimmed.toLowerCase() == 'b30d871ab7f51c18054f0e6d0921da16') {
      return false;
    }
    return RegExp(r'^[a-fA-F0-9]{32}$').hasMatch(trimmed) ||
        RegExp(r'^eyJ[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+$')
            .hasMatch(trimmed);
  }

  static BackupEnvelopePayload? parseEnvelopeOrNull(String rawJson) {
    final trimmed = rawJson.trimLeft();
    if (!trimmed.startsWith('{')) return null;
    try {
      final decoded = jsonDecode(trimmed);
      if (decoded is! Map<String, dynamic>) return null;
      final parsed = BackupEnvelopePayload.fromJson(decoded);
      if (parsed.format == BackupEnvelopePayload.formatMagic &&
          parsed.salt.trim().isNotEmpty &&
          parsed.iv.trim().isNotEmpty &&
          parsed.ciphertext.trim().isNotEmpty) {
        return parsed;
      }
      return null;
    } catch (_) {
      return null;
    }
  }
}
