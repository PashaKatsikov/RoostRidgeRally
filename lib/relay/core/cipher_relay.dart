import 'dart:typed_data';

// Seed for the obfuscation stream. Unique to Roost Ridge Rally — must match
// `_relaySeed` in tool/encode_relay_values.dart byte-for-byte. Rotate this
// (and re-run the encode tool) for every new app; never reuse a sibling's.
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

String revealRelay(List<int> encoded) {
  if (encoded.isEmpty) return '';
  final stream = _relayStream(encoded.length);
  final plain = Uint8List(encoded.length);
  for (var i = 0; i < encoded.length; i++) {
    plain[i] = (encoded[i] - stream[i] - (i * 31)) & 0xff;
  }
  return String.fromCharCodes(plain);
}
