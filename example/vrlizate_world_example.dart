import 'package:vrlizate_world/vrlizate_world.dart';

/// Escenario 1: Construcción fluida de un mundo con entidades y portales inter-mundo.
void scenarioBuildWorldAndPortals() {
  final plaza = VrWorldAddress(worldId: 'vrlizate.plaza', instanceId: 'local');
  final arena = VrWorldAddress(worldId: 'vrlizate.arena', instanceId: 'match-01');

  final builder = VrWorldBuilder(
    world: plaza,
    environmentPreset: VrWorldEnvironmentPreset.cyberpunkNeon,
    cellSizeMeters: 32,
  )
    ..placeEntity(
      id: 'tree-center',
      prototypeId: 'prop.cyber_tree',
      position: VrWorldPosition(-4, 0, -8),
    )
    ..placeEntity(
      id: 'kiosk-info',
      prototypeId: 'prop.info_kiosk',
      position: VrWorldPosition(3, 0, -5),
    )
    ..linkPortal(
      id: 'portal-arena',
      targetWorld: arena,
      localPosition: VrWorldPosition(0, 0, -14),
      triggerRadiusMeters: 2.5,
      label: 'Entrar a Cyber Arena',
    );

  final registry = builder.buildRegistry();
  final nearby = registry.queryRadius(
    center: VrWorldPosition(0, 1.6, -6),
    radiusMeters: 8.0,
  );
  final triggered = builder.findTriggeredPortal(VrWorldPosition(0.5, 1.6, -13));

  assert(nearby.length == 2);
  assert(triggered != null && triggered.targetWorld == arena);
  print(
    '[1] Mundo "${plaza.worldId}" creado: ${nearby.length} entidades cercanas, '
    'portal activado -> "${triggered!.label}"',
  );
}

/// Escenario 2: Streaming y caché LRU de regiones (chunks) alrededor del jugador.
Future<void> scenarioRegionStreamingCache() async {
  final world = VrWorldAddress(worldId: 'vrlizate.valley', instanceId: 'public');
  final grid = VrRegionGrid(
    world: world,
    gridId: 'valley-v1',
    cellSizeMeters: 20,
  );

  final cache = VrRegionCache<String>(
    grid: grid,
    maxEntries: 16,
    maxBytes: 64 * 1024,
    prefetchRadiusCells: 1,
    retentionRadiusCells: 2,
    provider: (key, cancellation) async {
      // Simula carga asíncrona de un chunk desde disco o HTTP Range (.vrlw)
      return VrRegionData(
        value: 'chunk(${key.x},${key.z})',
        sizeBytes: 1024,
      );
    },
  );

  final playerPos = VrWorldPosition(5, 0, -5);
  cache.updatePosition(playerPos);
  await cache.waitForIdle();

  final keyOrigin = grid.keyAt(playerPos);
  final loaded = cache.read(keyOrigin);
  assert(loaded != null && loaded.value == 'chunk(0,-1)');
  print(
    '[2] Vecindad precargada (${cache.snapshot.resident.length} chunks); '
    'celda actual: ${loaded!.value} (${loaded.sizeBytes} B)',
  );
  cache.dispose();
}

/// Escenario 3: Dirección canónica y coordenadas locales en metros (+X este, +Y arriba, -Z frente).
void scenarioSpatialAddressing() {
  final start = VrWorldPosition(0, 1.6, 0);
  final beacon = VrWorldPosition(6, 1.6, -8);
  final distance = start.distanceTo(beacon);
  assert((distance - 10.0).abs() < 1e-6);
  print('[3] Distancia euclidiana entre avatar y baliza: ${distance.toStringAsFixed(1)} m');
}

Future<void> main() async {
  scenarioBuildWorldAndPortals();
  await scenarioRegionStreamingCache();
  scenarioSpatialAddressing();
}
