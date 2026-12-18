# vrlizate_world

![Arquitectura de vrlizate_world](doc/overview.png)

Coordenadas locales en metros neutrales al renderizador, registro espacial de entidades, portales inter-mundo, caché de regiones con precarga (*streaming*) y formato binario de mundos `.vrlw` (`VRLW0001`) para el **VRlizate SDK** (`v1.0.0`).

> **100% Pure Dart** (sin dependencias de Flutter, GPU, Firebase ni red). Consulta también la [guía `.vrlw`](doc/vrlw_guide.md), la [especificación `.vrlw` v1 beta](doc/vrlw_format.md) y [CHANGELOG.md](CHANGELOG.md).

---

## ¿Qué resuelve y cuándo usarlo?

- **Modelar mundos extensos sin amarrarte a un motor gráfico:** coloca hasta 100,000 entidades en una cuadrícula X/Z (`+X` derecha, `+Y` arriba, `-Z` frente) y consulta cuáles rodean al jugador en microsegundos.
- **Conectar mundos mediante portales:** declara `VrPortalLink` con radio de activación para viajar entre salas o instancias distintas.
- **Streaming de regiones (*chunks*) sin trabar el hilo de UI:** usa `VrRegionGrid` + `VrRegionCache<T>` (con presupuestos de RAM, retención por histéresis y caché atómica en disco vía `vrlizate_world_io.dart`).
- **Empaquetar lugares descargables `.vrlw`:** crea archivos binarios con índice frontal, compresión `DEFLATE`/`STORE`, verificación SHA-256 y movimiento/interacciones declarativas acotadas sin ejecutar código descargado.

---

## Instalación

```yaml
dependencies:
  vrlizate_world: ^1.0.0
```

---

## Ejemplos de implementación

Todos los escenarios son ejecutables directamente desde [example/vrlizate_world_example.dart](example/vrlizate_world_example.dart).

### 1. Construir una plaza con entidades, ambiente y portales inter-mundo

```dart
import 'package:vrlizate_world/vrlizate_world.dart';

final plaza = VrWorldAddress(worldId: 'vrlizate.plaza', instanceId: 'local');
final builder = VrWorldBuilder(
  world: plaza,
  environmentPreset: VrWorldEnvironmentPreset.cyberpunkNeon,
  cellSizeMeters: 32,
)
  ..placeEntity(
    id: 'plaza-tree-1',
    prototypeId: 'tree.plaza',
    position: VrWorldPosition(-6, 0, -24),
  )
  ..linkPortal(
    id: 'portal-arena',
    targetWorld: VrWorldAddress(worldId: 'vrlizate.arena', instanceId: 'match-01'),
    localPosition: VrWorldPosition(0, 0, -12),
    triggerRadiusMeters: 2.0,
    label: 'Cyber Arena',
  );

final world = builder.buildRegistry();
final nearby = world.queryRadius(center: VrWorldPosition(0, 1.6, -20), radiusMeters: 15);
final portal = builder.findTriggeredPortal(VrWorldPosition(0, 1.6, -11.5));
```

### 2. Streaming y caché de chunks bajo demanda

```dart
final grid = VrRegionGrid(
  world: VrWorldAddress(worldId: 'vrlizate.valley', instanceId: 'public'),
  gridId: 'valley-v1',
  cellSizeMeters: 20,
);

final cache = VrRegionCache<String>(
  grid: grid,
  maxEntries: 16,
  maxBytes: 64 * 1024,
  prefetchRadiusCells: 1,
  retentionRadiusCells: 2,
  provider: (key, cancel) async => VrRegionData(
    value: 'chunk(${key.x},${key.z})',
    sizeBytes: 1024,
  ),
);

final playerPos = VrWorldPosition(5, 0, -5);
cache.updatePosition(playerPos); // Precarga la vecindad 3×3 automáticamente
await cache.waitForIdle();
final region = cache.read(grid.keyAt(playerPos));
cache.dispose();
```

### 3. Compilar e inspeccionar paquetes `.vrlw` desde línea de comandos

```sh
dart run tool/pack_vrlw.dart tool/fixtures/forest.vrlw.json build/forest.vrlw
dart run tool/read_vrlw.dart build/forest.vrlw
dart run tool/benchmark_vrlw.dart
```

---

## API principal

| Clase / Componente | Responsabilidad |
| --- | --- |
| `VrWorldAddress` & `VrWorldPosition` | Identidad (`worldId`, `instanceId`) y coordenadas en metros con límite `±10^7` m. |
| `VrWorldEntity` & `VrWorldRegistry` | Colocación de entidades con índice espacial en cuadrícula y `queryRadius`. |
| `VrWorldBuilder` & `VrPortalLink` | Constructor fluido de escenas con presets de cielo/niebla (`VrWorldEnvironmentPreset`) y portales. |
| `VrRegionGrid` & `VrRegionCache<T>` | Precarga de celdas vecinas, concurrencia acotada, histéresis, TTL y presupuesto LRU. |
| `VrRegionDiskCache` (`vrlizate_world_io.dart`) | Persistencia en disco con escrituras atómicas, poda por edad/tamaño y chequeo contra corrupción. |
| `VrlwBundleCodec`, `VrlwPlaceReader`, `VrlwRegionProvider` | Lectura/escritura `VRLW0001`, compresión independiente por región y decodificación en isolate. |

---

## Mundos vivos: movimiento declarativo, controles y sonido (`.vrlw` v1 beta)

La beta **VRLW v1** añade `VrlwMotionSpec`, `VrlwInteractionSpec` y `VrlwDayNightCycleSpec` sin ejecutar código arbitrario descargado:

- **Movimiento declarativo (`spin`, `bob`, `path`):** hasta 8 definiciones por mundo (`path` acepta 3–16 waypoints modelo-locales dentro de `±32` m y periodo 2–120 s). El host móvil en `vrlizate_apps` anima hasta 16 primitivas residentes a 30 Hz.
- **Controles cercanos (`toggleMotion`, `toggleAudio`):** hasta 8 interacciones con alcance máximo de 4 m y cooldown de 0.4 s.
- **Audio embebido:** el perfil móvil admite hasta 8 recursos no sonoros más 1 WAV PCM canónico (mono, 16 bits, 16 000 o 22 050 Hz, máx. 256 KiB / 8 s), inyectado por el host (`neom_sound`/SoLoud u otro adaptador).
- **Ciclo día/noche (`VrlwDayNightCycleSpec`):** duración visual de 120–7 200 s y hora inicial en `[0, 24)`.

Consulta [doc/vrlw_format.md](doc/vrlw_format.md#movimiento-e-interacciones-declarativos) y el [perfil móvil en `vrlizate_apps`](../vrlizate_apps/doc/vrlz_format.md#movimiento-controles-y-audio-de-mundos-v1-beta).

### Matriz de compatibilidad y congelamiento (`SDK 1.0.0`)

| Subconjunto `.vrlw` (`VRLW0001`, `schemaVersion: 1`) | Estado en `1.0.0` | Lectores mínimos | Política de compatibilidad |
| --- | --- | --- | --- |
| Contenedor base (`chunks` `store`/`deflate` + `sha256`, `origin` `local`/`wgs84-enu`, `prototypes`) | **Estable (`1.0`)** | `vrlizate_world >= 1.0.0` | Congelado byte a byte (`test/vrlw_bundle_test.dart`). |
| Recursos estáticos (`resources`, `prototypeBindings`, `audioEmitters`, `dependencies`) | **Beta acotada (`1.0`)** | `vrlizate_world >= 1.0.0`, `vrlizate_apps >= 1.0.0` | Validación estricta antes de GPU (`test/vrlw_resources_test.dart`). |
| Movimiento (`spin`/`bob`/`path`), `interactions` y `dayNightCycle` | **Beta acotada (`1.0`)** | `vrlizate_world >= 1.0.0`, `vrlizate_apps >= 1.0.0` | Omitidos si están vacíos; claves desconocidas fallan cerrado (`FormatException`). |

---

## Verificación

```sh
dart analyze lib test tool example
dart test
dart run example/vrlizate_world_example.dart
```

## Licencia

Apache License 2.0 — consulta [LICENSE](LICENSE).
