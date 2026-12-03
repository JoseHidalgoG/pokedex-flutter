# Rendimiento: navegar mientras se sincroniza

Evidencia de RNF-REN-05 y de PA-14 («Navegación durante la sincronización»). La pregunta es si la interfaz sigue fluida mientras la app descarga el catálogo completo de PokeAPI y guarda las imágenes. Se midió en el teléfono de la demostración con una compilación profile. Mientras corría la descarga, se desplazó la lista, se cambió de página y se abrieron detalles.

## Resumen

- Durante las dos pasadas completas medidas (157 fotogramas), ningún fotograma pasó de 16,7 ms. El peor tiempo de UI fue 10,1 ms y el peor de raster, 4,6 ms.
- Mientras se guardaban las 1025 imágenes (1266 fotogramas), solo uno pasó de 16,7 ms: un raster de 17,4 ms justo después de abrir un detalle.
- Los 23 fotogramas lentos de los cuatro recorridos (0,5 % de 5099) vienen todos de abrir un detalle, cerrarlo o cambiar de pestaña dentro de él. La referencia, sin pasada, tiene tantos como el recorrido A (10 frente a 8), así que no los causa la sincronización.
- El isolate de la interfaz no ejecutó SQLite en ningún momento: 0 muestras de `sqlite3` en todos los recorridos. Las consultas y escrituras corren en el isolate de Drift.

## Entorno

| | |
|---|---|
| Teléfono | Samsung Galaxy S23 Ultra (SM-S918U1): Snapdragon 8 Gen 2, Android 17 |
| Pantalla | 1080 × 2316 px a 450 dpi (384 × 823 dp); fluidez de movimiento «Estándar», 60 Hz |
| Compilación | profile (`flutter run --profile`) del commit `3f569eb`; Impeller sobre Vulkan |
| SDK | Flutter 3.47.7, Dart 3.13.5, DevTools 2.60.0 |
| Datos en el teléfono | catálogo completo (1025 Pokémon) e imágenes de las 1025 ilustraciones (132,6 MB) |
| Red | Wi-Fi doméstica |
| Fecha | 2 de diciembre de 2026 |

A 60 Hz cada fotograma dispone de 16,7 ms en el hilo de UI (construir, maquetar y pintar) y de otros 16,7 ms en el hilo raster (dibujar con la GPU). Los dos hilos trabajan a la vez sobre fotogramas distintos, así que el presupuesto se aplica a cada uno por separado. Las tablas dan también la parte que pasa de 8,3 ms, el presupuesto de una pantalla a 120 Hz, porque el teléfono admite ese modo.

## Escenario

Todos los recorridos siguen el mismo guion de unos 30 s. Los gestos se enviaron con `adb shell input`, para que fueran iguales en todos:

1. En el Catálogo, deslizar hacia abajo desde el principio de la lista («deslizar para actualizar»). Eso fuerza una pasada completa: 11 consultas `CatalogPage` de 100 Pokémon, y cada lote se guarda en SQLite en una transacción. Con la red de la prueba, la pasada dura entre 1 y 1,6 s.
2. Sin esperar a que termine la pasada, mientras el banner dice «Sincronizando…», lanzar la lista siete veces hacia abajo, hasta el final de la página.
3. Cambiar de página, alternando «Página siguiente» y «Página anterior».
4. Abrir el detalle del primer o del segundo Pokémon de la página, pasar a la pestaña siguiente con un deslizamiento lateral y volver con la flecha.
5. Repetir los pasos 2 a 4 hasta completar el tiempo.

| Recorrido | Qué corre durante los gestos | Duración | Fotogramas |
|---|---|---|---|
| Referencia | Nada: el gesto de actualizar no llegó a lanzar la pasada (ver «Notas») | 33,4 s | 1329 |
| A | La pasada completa forzada: 11 lotes en 1,59 s | 31,4 s | 1269 |
| B | La pasada completa (1,03 s) durante los últimos 8,3 s de «Guardar imágenes», que descarga las 1025 ilustraciones de 4 en 4 | 31,4 s | 1271 |
| C | «Guardar imágenes» después de borrarlas: 1025 ilustraciones en 23,2 s, 21,2 s de ellos con gestos. El recorrido C no desliza para actualizar | 30,4 s | 1230 |

## Método

- **Fotogramas.** En debug y profile, Flutter publica en el VM service un evento `Flutter.Frame` por fotograma con su tiempo de UI (`build`) y de raster (`raster`). Son los mismos datos que dibuja la vista Performance de DevTools. Un script conectado al VM service los guardó junto con las líneas `[sync]` y `[pokeapi]` de la consola. DevTools no estaba abierto durante estos cuatro recorridos.
- **Fotograma lento.** Cuenta como lento si su tiempo de UI o su tiempo de raster pasa del presupuesto. Es el mismo criterio con que DevTools marca un fotograma como lento.
- **Ventana de la pasada.** Empieza con la primera línea `[sync] presupuesto n/80 (background)` después del gesto. Termina cuando la fila `catalog` de `sync_metadata` deja de estar `in_progress`; el script la consultó cada 300 ms con la extensión de Drift.
- **Ventana de las imágenes.** Va de la primera a la última fecha de modificación de los archivos de `cache/pokemonImages`.
- **CPU.** El perfilador de la VM toma una muestra por milisegundo de cada isolate que está ejecutando código. La vista CPU Profiler de DevTools usa las mismas muestras, así que una muestra equivale a 1 ms de CPU de ese isolate.
- **Percentiles.** p50, p90 y p99 por rango más cercano; «máx.» es el fotograma más lento de la ventana. En las ventanas de menos de 100 fotogramas el p99 coincide con el máximo.
- **Datos.** Cada fotograma de los cuatro recorridos está en [`rendimiento/fotogramas.csv`](rendimiento/fotogramas.csv), con su recorrido, su segundo, su tiempo de UI, su tiempo de raster y la ventana en que cae.

## Resultados

### Fotogramas

Tiempos en milisegundos. Las ventanas en negrita son las que pide PA-14.

| Ventana | Fotogramas | UI p50 / p90 / p99 / máx. | Raster p50 / p90 / p99 / máx. | > 16,7 ms | > 8,3 ms |
|---|---|---|---|---|---|
| **A, durante la pasada** (0,7–2,3 s) | 95 | 3,5 / 5,9 / 10,1 / 10,1 | 2,1 / 2,6 / 4,3 / 4,3 | 0 | 2 (2,1 %) |
| **B, durante la pasada** (0,7–1,8 s) | 62 | 1,6 / 3,9 / 5,9 / 5,9 | 1,5 / 2,5 / 4,6 / 4,6 | 0 | 0 |
| B, mientras se guardan las imágenes (0–8,3 s) | 421 | 1,0 / 2,7 / 5,4 / 12,2 | 1,7 / 2,8 / 5,6 / 15,0 | 0 | 2 (0,5 %) |
| C, mientras se guardan las imágenes (0–21,2 s) | 845 | 0,5 / 1,7 / 4,3 / 9,1 | 1,6 / 2,6 / 5,2 / 17,4 | 1 (0,1 %) | 5 (0,6 %) |
| Referencia, guion completo | 1329 | 1,3 / 3,9 / 7,9 / 23,9 | 2,1 / 2,8 / 5,7 / 82,4 | 10 (0,8 %) | 17 (1,3 %) |
| A, guion completo | 1269 | 1,1 / 4,2 / 10,0 / 26,1 | 2,3 / 3,1 / 6,9 / 74,4 | 8 (0,6 %) | 25 (2,0 %) |
| B, guion completo | 1271 | 0,9 / 2,9 / 7,8 / 16,0 | 2,1 / 2,8 / 5,7 / 20,4 | 3 (0,2 %) | 17 (1,3 %) |
| C, guion completo | 1230 | 0,7 / 2,1 / 6,9 / 20,4 | 1,8 / 2,9 / 5,6 / 17,4 | 2 (0,2 %) | 13 (1,1 %) |

Cada gráfico tiene dos paneles: arriba el hilo de UI y abajo el raster. Un punto es un fotograma. Las bandas sombreadas son la pasada y la descarga de imágenes, y las líneas grises verticales marcan cada vez que se abre un detalle. Los huecos entre grupos de puntos son momentos sin animación, en los que Flutter no dibuja.

![Recorrido A](rendimiento/recorrido-a.png)

![Recorrido B](rendimiento/recorrido-b.png)

![Recorrido C](rendimiento/recorrido-c.png)

![Referencia](rendimiento/referencia.png)

### CPU por isolate

Milisegundos de CPU según las muestras del perfilador. La columna `sqlite3` cuenta las muestras con una función de `package:sqlite3` en la pila, es decir, llamadas a SQLite.

| Ventana | Isolate principal (UI) | Isolate de Drift | `sqlite3` en el principal | `sqlite3` en el de Drift |
|---|---|---|---|---|
| A, durante la pasada (1,59 s) | 658 ms (41 %) | 182 ms (11 %) | 0 ms | 150 ms |
| B, durante la pasada (1,03 s) | 497 ms (48 %) | 151 ms (15 %) | 0 ms | 121 ms |
| C, mientras se guardan las imágenes (21,2 s) | 6687 ms (32 %) | 59 ms (0,3 %) | 0 ms | 29 ms |
| Referencia, guion completo (33,4 s) | 3699 ms (11 %) | 156 ms (0,5 %) | 0 ms | 62 ms |
| A, guion completo (31,4 s) | 3536 ms (11 %) | 378 ms (1,2 %) | 0 ms | 246 ms |
| B, guion completo (31,4 s) | 4511 ms (14 %) | 269 ms (0,9 %) | 0 ms | 177 ms |
| C, guion completo (30,4 s) | 7536 ms (25 %) | 83 ms (0,3 %) | 0 ms | 40 ms |

Durante la pasada, el isolate principal reparte su tiempo entre tres trabajos:

- repintar la lista que se está desplazando;
- convertir cada lote en entradas y calcular su huella: aparece código de la app en 142 de las 658 muestras de A;
- enviar sentencias a Drift y leer las filas que devuelve: aparece código de drift en 138.

Ese trabajo llega en trozos cortos entre fotograma y fotograma, y por eso el p99 del hilo de UI se queda en 10,1 ms.

Durante la descarga de imágenes, la mitad de las muestras del isolate principal son E/S de `dart:io`: sockets y archivos de `flutter_cache_manager`. Es E/S asíncrona y también se reparte entre fotogramas, así que el p99 del hilo de UI fue 4,3 ms.

El heap de Dart del isolate principal estuvo entre 19,5 y 36,5 MB en los cuatro recorridos (consultado cada segundo aproximadamente). Las imágenes decodificadas viven en el motor y no cuentan en ese heap.

### Dónde están los fotogramas lentos

Los cuatro recorridos tienen 23 fotogramas de más de 16,7 ms. Todos siguen a un gesto de navegación:

| Gesto anterior | Fotogramas lentos |
|---|---|
| Abrir un detalle | 13 |
| Cerrar un detalle | 8 |
| Deslizar entre las pestañas del detalle | 2 |
| Desplazar la lista, cambiar de página o la pasada | 0 |

Todos caen en los 170 ms siguientes al gesto salvo uno, que llega 0,7 s después de abrir un detalle: es el repintado al recibir la descarga de ese detalle. Los más lentos son cuatro rasters de 82, 74, 70 y 51 ms, cada uno entre 95 y 145 ms después de abrir o cerrar un detalle, en la referencia y en el recorrido A. Cada uno equivale a perder de 3 a 5 fotogramas en ese momento. En los recorridos B y C ninguna apertura de detalle pasó de 17,4 ms. La referencia, sin pasada, tiene el mismo patrón que A, así que estos fotogramas son el coste de la navegación al detalle y no de la sincronización.

## Capturas de DevTools

Se tomaron en un quinto recorrido, con DevTools conectado: el mismo guion durante 20 s y una pasada completa entre los fotogramas #110 y #184. En ese recorrido la pasada duró 1,2 s, y su fotograma más lento tardó 6,4 ms de UI y 9,9 ms de raster.

**El teléfono durante la pasada.** El banner dice «Sincronizando… · En línea · Puedes seguir navegando» mientras la lista se desplaza.

![Teléfono durante la pasada](rendimiento/telefono-sincronizando.png)

**Performance, fotogramas #100 a #220.** Todas las barras quedan muy por debajo de la línea de 60 FPS y ninguna sale como lenta. La barra alta y gris del #100 es solo la marca del fotograma seleccionado: tardó 1,5 ms de UI.

![Fotogramas en DevTools](rendimiento/devtools-fotogramas.png)

**CPU Profiler del isolate principal, Call Tree.** El tiempo se va en dibujar fotogramas (`_drawFrame`, 43 %), en las continuaciones asíncronas (`_startMicrotaskLoop`, 30 %), donde llegan las respuestas de la red y de Drift, y en empezar cada fotograma (`_beginFrame`, 11 %).

![Call Tree del isolate principal](rendimiento/devtools-cpu-call-tree.png)

**CPU Profiler del isolate principal, Bottom Up por tiempo propio.** Ninguna función de `sqlite3` aparece en este isolate. Lo que corresponde a la base es leer filas ya obtenidas (`SqlTypes.read`) y enviar mensajes al isolate de Drift (`_SendPort._sendInternal`). La huella SHA-256 de los lotes (`_Sha32BitSink.updateHash`) suma 15 ms. La primera fila, `_reportTaskEvent`, es la grabación de la línea de tiempo que activa DevTools: en los recorridos medidos sin DevTools apenas aparece (3 muestras).

![Bottom Up del isolate principal](rendimiento/devtools-cpu-bottom-up.png)

**CPU Profiler del isolate de Drift, Bottom Up por tiempo propio.** Aquí sí está SQLite: `sqlite3_step` ocupa el 37 % y las lecturas de columnas (`sqlite3_column_*`) otro 30 % aproximadamente.

![Bottom Up del isolate de Drift](rendimiento/devtools-cpu-drift.png)

## Por qué la interfaz no se bloquea

- **SQLite corre en otro isolate.** `driftDatabase` (drift_flutter) abre la base con `NativeDatabase.createBackgroundConnection`. Todas las consultas y escrituras corren en el isolate «Drift isolate worker»; el isolate principal solo envía las órdenes y recibe filas.
- **Un lote, una transacción.** `CatalogDao.saveCatalogPage` guarda en una sola transacción los 100 Pokémon del lote, sus tipos y estadísticas y el avance en `sync_metadata`. Por eso las consultas observadas se recalculan una vez por lote, no una vez por fila.
- **Las pantallas no esperan a la red.** La lista observa un `Stream` de Drift a través de Riverpod, y la pasada corre en `SyncScheduler`. Cada lote guardado repinta la página visible. Solo el `RefreshIndicator` espera el `Future` de la pasada para ocultar su indicador, y esperar un `Future` no bloquea el hilo.
- **Solo se construye lo visible.** `ListView.builder` construye solo las filas que están en pantalla, de una página de 50.
- **Las imágenes se decodifican al tamaño en que se muestran.** `PokemonCachedImage` y `DetailArtwork` piden `memCacheWidth` según el tamaño en pantalla y la densidad (`decodedPixelsFor`). Así, una ilustración de 475 × 475 px no se decodifica entera para una miniatura. La decodificación ocurre en los hilos del motor, fuera del isolate de UI.
- **El trabajo que sí corre en el isolate principal es corto.** Decodificar cada respuesta, convertirla en entradas, calcular las huellas y la E/S de las descargas son tareas asíncronas que se ejecutan entre fotogramas. Las tablas de CPU muestran cuánto ocupan, y las de fotogramas que no llegan a retrasar ninguno.

## Cómo repetir la medición

1. Conectar el teléfono por USB y ejecutar `flutter run --profile`. Los emuladores no admiten el modo profile.
2. Abrir la URL de DevTools que imprime `flutter run`. Entrar primero en **Performance**, para que empiece a recoger fotogramas, y después en **CPU Profiler** y pulsar «Record».
3. En la app, ir al Catálogo y deslizar hacia abajo desde el principio de la lista. Mientras el banner dice «Sincronizando…», desplazar la lista, cambiar de página y abrir dos detalles.
4. En CPU Profiler, pulsar «Stop». En **Bottom Up**, ordenar por **Self Time** para ver arriba las funciones más costosas. «Duration» es el tiempo de CPU muestreado, no el tiempo que duró la grabación.
5. Para ver el isolate de Drift, elegirlo en el selector de isolates de la barra inferior de DevTools («Drift isolate worker for …/pokedex.sqlite») y pulsar «Load all CPU samples».
6. En **Performance**, cada barra es un fotograma, con su tiempo de UI y de raster; al pasar el ratón se ve su número. Las que pasan del presupuesto salen marcadas como lentas.
7. Para el recorrido con imágenes, en Ajustes › Imágenes pulsar «Borrar imágenes» y después «Guardar imágenes para usar sin conexión», y repetir el paso 3 durante la descarga.

Cada pasada forzada gasta 11 llamadas a PokeAPI, y abrir un detalle que no se descargó en los últimos 5 minutos gasta otra. PokeAPI admite 100 llamadas por hora y por IP, y el teléfono y el emulador cuentan juntos si comparten red. Conviene no repetir el escenario más de tres o cuatro veces por hora, ni hacerlo cerca de la 1:00 UTC (21:00 en República Dominicana), cuando PokeAPI se reinicia.

## Notas

- **La referencia no tuvo pasada.** Antes de la referencia, unos ensayos en el emulador y en el teléfono, conectados a la misma red, gastaron el límite de PokeAPI. Un lote recibió HTTP 429, y la app bloqueó su presupuesto 10 minutos, como dice el [ADR-0004](adr/0004-reintentos-presupuesto-y-una-sincronizacion-por-recurso.md). El gesto de actualizar de la referencia no lanzó ninguna consulta, así que ese recorrido sirve de comparación: los mismos gestos, sin pasada.
- **La referencia usó la primera versión del guion.** Esa versión lanzaba además la lista una vez hacia arriba en cada vuelta y cambiaba de página en el orden siguiente, siguiente, anterior. Se quitó para A, B y C porque, cerca del principio de la lista, ese lanzamiento volvía a disparar «deslizar para actualizar».
- **Los gestos tienen un pequeño coste propio.** Cada orden `adb shell input` arranca un proceso en el teléfono, así que las cifras son, si acaso, algo peores que con el dedo.
- **La red de la prueba era rápida.** Con Wi-Fi cada lote tardó entre 55 y 300 ms, y la pasada entera entre 1 y 1,6 s. Con datos móviles dura más, pero el trabajo por lote en el teléfono es el mismo.
