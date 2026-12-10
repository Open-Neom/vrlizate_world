import 'package:vrlizate_world/vrlizate_world.dart';

/// Minimal example constructing a validated world instance address.
VrWorldAddress buildObservatoryAddress() {
  return VrWorldAddress(
    worldId: 'nexus_observatory',
    instanceId: 'main_shard_01',
  );
}

void main() {
  final address = buildObservatoryAddress();
  assert(address.worldId == 'nexus_observatory');
}
