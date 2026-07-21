// ignore_for_file: avoid_print

import 'dart:typed_data';

// Cipher seed for Roost Ridge Rally. MUST stay byte-for-byte identical to
// `_relaySeed` in lib/relay/core/cipher_relay.dart, or the decode round-trip
// breaks and every encoded URL becomes garbage.
const List<int> _relaySeed = <int>[
  82, 111, 111, 115, 116, 82, 105, 100, 103, 101, 46, 82, 97, 108, 108,
  121, 46, 50, 48, 50, 54, 46, 99, 114, 120,
];

int _seedState() {
  var hash = 0x811c9dc5;
  for (final byte in _relaySeed) {
    hash = (hash ^ byte) & 0xffffffff;
    hash = (hash * 0x01000193) & 0xffffffff;
  }
  return hash;
}

Uint8List _relayStream(int length) {
  var state = _seedState();
  final out = Uint8List(length);
  for (var i = 0; i < length; i++) {
    state = (state * 1664525 + 1013904223) & 0xffffffff;
    out[i] = (state >> 24) & 0xff;
  }
  return out;
}

List<int> fold(String value) {
  final bytes = Uint8List.fromList(value.codeUnits);
  final stream = _relayStream(bytes.length);
  return List<int>.generate(
    bytes.length,
    (i) => (bytes[i] + stream[i] + (i * 31)) & 0xff,
  );
}

String unfold(List<int> encoded) {
  final stream = _relayStream(encoded.length);
  return String.fromCharCodes(
    List<int>.generate(
      encoded.length,
      (i) => (encoded[i] - stream[i] - (i * 31)) & 0xff,
    ),
  );
}

void main() {
  const values = <String, String>{
    'config': 'https://roostridgerally.com/config.php',
    'privacy': 'https://roostridgerally.com/privacy-policy.html',
    'support': 'https://roostridgerally.com/support.html',
    'gcd': 'https://gcdsdk.appsflyer.com/install_data/v5.0/',
    'webkit': '605.1.15',
    'safari': '18.5',
    'safariTail': '604.1',
    'appsFlyerDevKey': 'jhkthvHWaXJqZtmMfKENLS',
    'firebaseProjectNumber': '619174532962',
    'oneLinkHost': 'roostridgerally.onelink.me',
  };

  for (final entry in values.entries) {
    final encoded = fold(entry.value);
    print('${entry.key}: <int>[${encoded.join(', ')}]');
    if (unfold(encoded) != entry.value) {
      throw StateError('Round-trip failed for ${entry.key}');
    }
  }
  print('VERIFY: all values round-tripped');
}
