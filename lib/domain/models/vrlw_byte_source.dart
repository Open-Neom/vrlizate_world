import 'dart:typed_data';

import 'package:vrlizate_core/vrlizate_core.dart';

import '../../utils/constants/vr_world_constants.dart';

/// Bounded random access to a single immutable .vrlw representation.
///
/// Sources return exactly the requested bytes or fail. A successful first read
/// establishes [length]; a source must not silently switch versions afterward.
abstract interface class VrlwByteSource implements VrWorldByteRepository {
  static const maxLength = VrWorldConstants.vrlwMaxFileBytes;
  static const maxReadLength = VrWorldConstants.vrlwMaxReadLength;

  @override
  int? get length;
  @override
  Future<Uint8List> readRange(int offset, int length);
  @override
  Future<void> close();
}
