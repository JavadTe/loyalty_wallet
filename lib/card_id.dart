import 'dart:math';

/// Makes a random card ID: 32 lowercase hex characters (128 random bits).
///
/// IDs are not secret. They only tell cards apart, so the same card can be
/// recognised after it is edited, restored or synced. [random] lets tests pass
/// a predictable source.
String generateCardId([Random? random]) {
  final source = random ?? Random.secure();
  final buffer = StringBuffer();

  for (var i = 0; i < 16; i++) {
    buffer.write(source.nextInt(256).toRadixString(16).padLeft(2, '0'));
  }

  return buffer.toString();
}
