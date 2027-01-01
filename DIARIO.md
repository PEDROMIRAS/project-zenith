# Diario de Project Zenith

Para cerrar una sesión y seguir otro día sin perder nada. Lo primero que hay que leer al volver, y lo último que se actualiza al terminar.

- Qué es el juego y qué se ha decidido: [DISENO.md](DISENO.md)
- Cómo se juega: [README.md](README.md)
- Qué cambió exactamente en cada paso: `git log`

## Dónde estamos

**Rama:** `valle-de-alba`, juntada con `main` y subidas las dos a GitHub (1 de enero de 2027) hasta el ciervo marchito (`c5876ee`) y esta nota. Lo posterior está solo en este PC.

**Hecho:** la primera región se juega de principio a fin: aldea con vecinos, tiendas y casas en las que se entra, taberna, lago, bosque y templo con su jefe.

**En curso:** terminar la zona 1, puliendo detalles y con los mejores gráficos posibles: «que parezca un bosque real, empieza por las plantas». Las plantas están hechas y corregidas tras probarlas (29 de diciembre de 2026); falta que quien dirige el juego dé el visto bueno. La luz y la niebla están hechas (29 de diciembre de 2026), también a falta de su visto bueno. El lago, el templo, la taberna y el color de cada zona están hechos (30 de diciembre de 2026) y hay que verlos jugando: ver [Reflejos, resplandor y color](#reflejos-resplandor-y-color).

**Para seguir:** de la [revisión](#revisión-del-27-de-diciembre-de-2026) quedan el 10, que tiene que decidir quien dirige el juego, y el 14. Falta mirar jugando que el puntero desaparece al empezar (punto 4).

**Lo próximo:** el primer poder, un tajo de luz a distancia que se carga peleando. El [diseño](docs/superpowers/specs/2026-12-30-tajo-de-luz-design.md) está aprobado (30 de diciembre de 2026). Va en tres partes: **1, el tajo y su carga; 2, tocar el árbol y el recuerdo; y 3, el desfiladero y los grupos: hechas las tres** (31 de diciembre de 2026) y pendientes de que las pruebe quien dirige el juego.

**Siguiente, propuesto y sin empezar:**

- El Bosque Profundo (segunda región). Va en cuatro partes ([diseño](docs/superpowers/specs/2026-12-31-bosque-profundo-design.md)): **hechas la 1, la tierra; la 2, el ciervo marchito, y la 3, el pueblo y su guardiana**, ver [parte 1](#el-bosque-profundo-parte-1-la-tierra), [parte 2](#el-bosque-profundo-parte-2-el-ciervo-marchito) y [parte 3](#el-bosque-profundo-parte-3-raigal-y-hedra). La 4 (árbol, jefe y poder) necesita decisiones de quien dirige el juego
- Música
- Que el personaje se pueda hacer una casa. Idea de quien dirige el juego, aplazada; saldría de las mismas piezas que las casas de la aldea
- Versión web. Probado el 27 de diciembre de 2026 en el PC con el motor gráfico de los navegadores (`--rendering-method gl_compatibility`), todavía no en un navegador:
  - El juego arranca, y Terrain3D y Effekseer traen versión web. Voxel Tools no, pero no se usa.
  - Las plantas salen blancas: `leaves.gdshader` usa `textureQueryLod`, que ahí no existe.
  - Se pierden la niebla volumétrica, el suavizado de bordes SMAA, el desenfoque de las conversaciones y la luz bajo la piel; la luz general sale más dura.
  - Las texturas importadas ocupan unos 450 MB: hay que reducirlas para que cargue en un tiempo razonable.
  - En el PC el juego usa hasta 1,3 GB de memoria de vídeo: es mucho para un navegador.
  - Faltan la configuración de exportación y las plantillas de exportación de Godot.
  - Pendiente de decidir: descargar las plantillas y preparar una versión de prueba.

## Cómo se ve la zona 1

Mirado el 29 de diciembre de 2026 en 24 capturas (`project-zenith-recursos/antes`; se repiten con `tour.gd`). De más a menos grave:

- [x] **Plantas:** era lo que menos realista parecía: copas y hierba eran recortes planos. Hecho, ver [El bosque nuevo](#el-bosque-nuevo).
- [x] **Luz:** plana y con una bruma lechosa; la sombra del bosque salía azulada; las caras claras salían quemadas y había una trama de puntos en las sombras de la piel y la ropa. Hecho, ver [Luz y niebla](#luz-y-niebla).
- [x] **Lago:** no reflejaba los árboles, solo el cielo, y al personaje le salía un borde blanco. Hecho.
- [x] **Templo:** el filtro morado aplanaba todo, y las montañas del fondo se quedaban amarillas y verdes. Hecho.
- [x] **Interiores:** la taberna estaba iluminada por igual, sin ambiente. Hecho; las casas solo han ganado velas encendidas.
- [x] **Bordes del valle:** detrás de la aldea no había nada. Hecho, ver [Detrás de la aldea](#detrás-de-la-aldea).

Coste de la iluminación que Godot tiene y el juego no usa, en ms por imagen a 1920x1080 en una RTX 3070 Ti (`cost.gd`; el límite para 60 imágenes por segundo es 16,6):

| | Plaza | Taberna | Lago | Bosque | Templo |
|---|---|---|---|---|---|
| Ahora | 4,4 | 3,9 | 4,6 | 6,8 | 4,1 |
| Con SSIL, SSR y SDFGI | 6,1 | 5,8 | 6,4 | 8,5 | 6,0 |

Con solo encenderla mejoran la taberna y algo el lago; en la aldea apenas se notaba, porque lo que fallaba allí eran las plantas. La tabla es de antes del bosque nuevo.

### El bosque nuevo

Hecho el 29 de diciembre de 2026 a partir de plantas escaneadas de Poly Haven (CC0). El antes está en `project-zenith-recursos/antes` y el después en `despues`.

- **Árboles:** seis abetos (tres adultos y tres jóvenes) y dos árboles de hoja ancha, con tronco, ramas y hojas de verdad. En la plaza hay ahora un árbol grande.
- **Suelo:** hierba, trigo, helechos, ortigas, celidonias, arbustos, arbolillos y ramas secas caídas. En el prado de la aldea la hierba es alta y hay flores y matorrales, fuera de caminos, patios y puertas.
- **Tres versiones de cada árbol:** la completa hasta 17 m, una ligera hasta 45 m y, más lejos, ocho fotos del árbol, de las que se ve la del lado que toca (`distant_tree.gdshader`). La sombra la hace una cuarta versión, muy ligera, que nunca se ve.
- **Coste** a 2560x1440 en una RTX 3070 Ti, corriendo de la aldea al templo (`run.gd`, media / 99 % de las imágenes por debajo de, en ms; el límite para 60 imágenes por segundo es 16,6): aldea 8,9 / 11,1; prado 9,1 / 11,9; bosque 11,2 / 14,1; templo 6,8 / 8,4. De 3.213 imágenes, dos pasaron del límite (18,9 y 20,8). Medido sin enemigos peleando.
- **Peso:** `props/` y `terrain/` pasan de 38 a 84 MB.
- **Raíces, ruinas y casas** no se han movido; los árboles, sí han cambiado de forma, y hay abetos jóvenes nuevos a más de 6 m del camino.

**Segunda vuelta.** Al probarlo, quien dirige el juego dijo: «la vegetación ha disminuido, su generación es lenta, a veces parece que no hay ramas, quiero algo más realista». Las causas y lo que se hizo:

| Lo que se notaba | Causa | Arreglo |
|---|---|---|
| Parecía que no había ramas | Al aligerar cada árbol se perdían ramas enteras: en los abetos, cerca del 80 % a media distancia | Las ramas se vuelven a dibujar una a una como tubos finos a partir del escaneo |
| Menos vegetación | Copas aclaradas al 70 % y poca planta en el suelo | Copas enteras; más árboles; más del doble de helechos; 1.295 arbustos y 424 arbolillos nuevos; 145.000 matas de hierba, más alta y tupida en el prado |
| Las plantas aparecían tarde | Terrain3D las enseña de golpe por cuadros de 32 m, a veces a menos de 17 m | Cada planta crece poco a poco a su propia distancia, entre 30 y 140 m según cuál sea (`plants.gdshaderinc`) |

`test_world.gd` comprueba ahora que las hojas tienen rama cerca y que ninguna planta aparece por cuadros.

### Luz y niebla

Hecho el 29 de diciembre de 2026. Todo está en `tools/world_head.txt`, menos el color de la niebla, que lo pone `light_tree.gd` en cada imagen (`LIVE_MIST` y, cerca del templo, `DEAD_MIST`).

- **Aire limpio en general y bruma solo donde toca.** Antes había el mismo velo gris en todo el valle. Ahora hay poca niebla, algo azul con la distancia, y dos bancos de bruma: dentro del bosque (`ForestMist`) y sobre el agua (`LakeMist`). Mirando hacia el sol, la del bosque se enciende entre los árboles.
- **Sombra del bosque:** la luz de relleno viene menos del cielo azul y más de un tono neutro.
- **Caras claras:** menos brillo y menos exposición; Alba ya no sale quemada.
- **Trama de puntos:** la hacía la sombra difuminada del sol (`light_angular_distance`), que se calcula con pocas muestras. Quitada.
- **Hojas y troncos ante la cámara:** las copas desaparecen antes de tapar al personaje, y los troncos se borran en un tramo corto en vez de quedarse a medias en una trama de puntos.
- **Coste:** ninguno que se note. El mismo recorrido a 2560x1440 da la misma media (aldea 8,8; prado 9,0; bosque 11,1; templo 6,7 ms) y ninguna imagen pasa de 16,6.

El sol de la luz está a 35° de altura y el del cielo pintado, a 8°: la dirección coincide y la altura no. A 8°, los montes dejarían seguramente casi todo el valle en sombra.

### Reflejos, resplandor y color

Hecho el 30 de diciembre de 2026. Quien dirige el juego preguntó por un motor mejor (se propuso seguir en Godot) y pidió ocho técnicas. Capturas: `despues/render_*.jpg`.

| Técnica | Cómo queda |
|---|---|
| Reflejos planos | Nuevo. Una segunda cámara bajo el agua dibuja el valle del revés (`lake.gd`, `water.gdshader`). Trabaja solo a menos de 70 m del lago y si se ve; más lejos, el agua refleja el cielo |
| Gradación de color | Nuevo. Cada zona tiene su tinte, contraste y exposición: valle, bosque, templo marchito, templo sanado y taberna (`grading.gd`). El filtro del templo deja ver el color de cada cosa y alcanza los montes |
| Resplandor emisivo | Velas con llama, ventanas y farol más vivos, y vetas violetas en raíces y criaturas. Las vetas ya existían, pero su textura estaba casi vacía y no se veían |
| Luz volumétrica | Rayos de sol más marcados, bruma baja en el templo (se aclara al sanar) y humo en la taberna |
| Luz direccional | Sombras de contacto de Godot 4.8: las pequeñas, bajo piedras, hojas y pies |
| Instanciado procedural | Ya estaba en las plantas. Se añaden unos 3.000 grupos de guijarros en la orilla y los caminos, mojados junto al agua (`pebbles.gdshader`) |
| Mallas con esqueleto y texturas PBR | Ya estaban: los 18 personajes tienen esqueleto, y solo van sin relieve ojos, pelo, líquidos, llamas y alguna pieza menor |

- **Coste** a 2560x1440 en una RTX 3070 Ti, con la ventana delante y sin enemigos peleando (media / 99 %, en ms): aldea 10,0 / 13,7; prado 12,0 / 15,7; bosque 11,1 / 15,5; templo 7,3 / 8,7. De 2.900 imágenes, una pasó de 16,6 (19,7). El espejo cuesta 2,3 donde se ve el lago; las sombras de contacto, hasta 1,2 en el bosque.
- **Queda poco margen** en el prado y el bosque: lo próximo que se añada allí tiene que salir barato.
- Cada zona se retoca en las listas del principio de `grading.gd`, sin regenerar nada.

### Partículas, salto, zoom y laderas

Hecho el 30 de diciembre de 2026, tras probarlo quien dirige el juego: «faltan partículas en todo, que pueda acercar o alejar la vista con la ruleta, los arbustos de las pendientes no están pegados al suelo» y «también se debe poder saltar con el espacio». Capturas en `project-zenith-recursos/despues` (`aire_*.jpg`, `salto.jpg`).

- **Aire** (`air.tscn` y `air.gd`, sigue a la cámara): polvo que brilla donde da la luz, hojas secas que caen en el bosque y esporas junto al árbol, moradas o doradas cuando ya está curado. Mosquitos sobre el lago. Cuesta unos 0,1 ms.
- **Cantidad:** la primera versión era demasiado («te has pasado con las partículas») y se bajó a entre un cuarto y la mitad, más pequeñas y tenues; andar ya no levanta polvo. Lo que se añada tiene que notarse solo al fijarse. Se ajusta con `amount` y `size` en `air.tscn`, `spores.tscn` y `embers.tscn`.
- **De las cosas:** pavesas en los fuegos y la fragua, chispas al martillear, esporas en las criaturas y el jefe (se apagan al morir), y polvo al correr, rodar, saltar, caer y con los golpes del jefe. En el lago, gotas.
- **Salto:** Espacio; rodar queda solo en **Mayús**. Sube 1,2 m, perdona 0,13 s al salir de un borde o antes de caer, y no se puede rodar en el aire. La onda del jefe pasa por debajo de quien salta.
- **Nadie sale del valle saltando:** por todas partes lo cierra la roca. Comprobado con un personaje que salta contra los bordes en 42 sitios, 25 s en cada uno (`climb.gd`), y en otros 64 por el sur (`climb_south.gd`).
- **Zoom:** la rueda, de 2,2 a 9,5 m. Se recuerda al descansar, no al cerrar el juego.
- **Laderas:** la base de cada planta sigue la pendiente aunque crezca recta, y se hunde en los filos; rocas y tocones se tumban con el terreno y los troncos entran más. Los guijarros son más planos y del color de la tierra. Lo comprueba `test_world.gd`.
- **Coste** a 2560x1440, como en la tabla anterior (media / 99 %, en ms): aldea 11,2 / 13,8; prado 12,2 / 15,8; bosque 11,6 / 15,9; templo 7,3 / 9,1. De 2.795 imágenes, siete pasaron de 16,6 (la peor, 27,6).

### El tajo de luz, parte 1

Hecho el 30 de diciembre de 2026 ([plan](docs/superpowers/plans/2026-12-30-tajo-de-luz-1.md)).

- **Cómo va:** se mantiene el botón derecho o la K; la espada se enciende del todo a los 0,6 s y al soltar sale `light_slash.tscn`. Un golpe, rodar, saltar o abrir un menú lo cancelan sin gastarlo.
- **Carga:** tres golpes acertados dan uno, dos como mucho; las marcas están bajo la vida.
- **Para probarlo** sin tener que conseguirlo: `godot --path . --script ../project-zenith-recursos/scripts/try_slash.gd`, que usa la partida de las pruebas.
- **Coste** en el bosque a 2560x1440: menos de 1 ms. La primera vez que se lanzaba había un tirón de una imagen (37 ms): ver la parte 2.
- Lo comprueba `test_slash.gd`. Captura: `despues/tajo.jpg`.

### El tajo de luz, parte 2: el recuerdo

Hecho el 31 de diciembre de 2026 ([plan](docs/superpowers/plans/2026-12-31-tajo-de-luz-2.md)).

- **Cómo va:** con el árbol sano, el objetivo y el minimapa llevan hasta él y sale «Tocar el árbol». El protagonista apoya la mano, llega un destello dorado y se ve a sí mismo, de guardián y sin capucha, alzar la espada, que se enciende. Dos frases, y vuelve con la hoja brillando y el aviso del botón. Unos 12 segundos, según lo que se tarde en leer.
- **Dónde está:** `memory.gd` (frases, planos y tiempos, arriba del todo), color `MEMORY` en `grading.gd`, `blade.gd` (la hoja que brilla) y `lift()` en `puppet.gd` (alzar la mano; no hay animación para eso).
- **Propuesto, sin que lo pidiera quien dirige el juego:** las dos frases, el objetivo «Toca el árbol de luz» y que el guardián vaya sin capucha.
- **Partidas anteriores** con el árbol ya salvado: basta con volver y tocarlo. Si se cierra el juego a mitad del recuerdo, se repite.
- **De paso:** las motas del árbol eran cuadrados y ahora son redondas; los avisos llevan borde oscuro para leerse sobre suelo claro.
- **El tirón del primer tajo:** el recuerdo dibuja uno detrás del destello. Con la caché de sombreadores vacía, la peor imagen baja de 11,0 a 8,6 ms (`first_slash.gd`); los 37 ms de la parte 1 no se han vuelto a ver, ni con recuerdo ni sin él.
- **Para probarlo** sin vencer a la bestia: `godot --path . --script ../project-zenith-recursos/scripts/try_memory.gd`. Capturas: `memory.gd`, en la misma carpeta. Lo comprueba `test_memory.gd`.

### El tajo de luz, parte 3: el desfiladero y los grupos

Hecho el 31 de diciembre de 2026. Lo comprueba `test_gorge.gd`.

- **El desfiladero:** sale por detrás del templo, unos 35 m en curva entre paredes de roca, y sale por una niebla al Bosque Profundo. No se trepa por sus paredes ni saltando (`climb_gorge.gd`).
- **Las raíces gruesas** (`thick_roots.gd`) no mueren con la luz del árbol. La espada rebota y un aviso lo dice; el tajo las corta: lo de arriba cae y todo se hunde en segundo y medio. Queda guardado en la partida (`gorge_open`).
- **Los grupos** (`pack.gd`): con el árbol sano, dos grupos de tres criaturas en el camino del bosque.
- **Minimapa** 65 m más al norte.
- **Coste** a 2560x1440 (`packs_cost.gd`, imagen típica / 99 % por debajo de, en ms): bosque con un grupo delante 11,7 / 15,1; desfiladero 6,4 / 9,4; niebla del final 6,9 / 11,6, con una sola imagen de 44 ms al llegar.

### Detrás de la aldea

Hecho el 31 de diciembre de 2026, a petición de quien dirige el juego: «el pueblo no puede quedar con un vacío detrás». Pidió montaña, cascada o bosque, y están las tres. Todo sale de `south()` y `woods()` en `tools/world.gd`.

- **Bosque:** sube desde el final de la calle, más claro delante de la cascada para que se vea desde la plaza y la calle.
- **Cascada** (`waterfall.tscn`): cae 21 m desde un cortado a una poza con rocas. Está en la esquina suroeste porque es donde le da el sol. Suena con el agua del lago, más grave.
- **Montaña:** cierra el valle con una cumbre de roca por encima de los árboles.
- **Se puede ir:** primero era paisaje tras un muro bajo, y quien dirige el juego pidió quitarlo: «el muro sobra, que se pueda mover el personaje por ahí». Un sendero (`TRAIL`) lleva de la calle a la poza, y en ella se entra como en el lago. El límite es la roca. `props/village_wall.tscn` ya no se usa; se queda porque quitarlo de `tools/props.gd` cambiaría la forma de las demás piezas.
- **Coste dentro del bosque:** 10,4 / 11,8 en el sendero, 8,6 / 10,3 ante la poza y 11,5 / 12,8 mirando de vuelta a la aldea.
- **Coste** a 2560x1440 (`south_cost.gd`, imagen típica / 99 % por debajo de, en ms), mirando al sur: plaza 9,3 / 11,2; calle 10,6 / 12,1; prado 11,5 / 13,0. Hacia el norte, la plaza da 8,9 / 10,9.
- `test_world.gd` comprueba que desde la plaza siempre hay montaña antes que cielo. Las capturas se repiten con `south.gd`.

### Animales, puertas, cofres e inventario

Hecho el 31 de diciembre de 2026, a petición de quien dirige el juego: «Falta vida animal en el juego, puertas que se abran y se cierren, cofres para guardar objetos, un inventario con una interfaz depurada».

- **Animales** (`animal.gd`, sitios en `animals()` de `tools/world.gd`): 46, cinco de ellos solo tras sanar el árbol. Pastan, picotean, miran alrededor y huyen si te acercas; los cuervos echan a volar y vuelven a su sitio. Nada les hace daño. Lejos de la cámara se paran y se dejan de ver.
- **Ciervos:** al principio solo junto a la cascada; al sanar el árbol vuelven también al bosque del norte. La frase de Lía se cambió para que cuadre. No tienen animación de andar: pastan quietos o corren.
- **Puertas** (`house_door.tscn`): las de las siete casas empiezan cerradas y se abren y cierran con la E. No empujan ni atrapan a nadie. No se guarda cómo quedaron. La de la taberna sigue siendo un paso a otra sala.
- **Cofres** (`chest.tscn`): uno en la plaza y otro en el cuarto de la taberna, con lo mismo dentro (`Game.stored`). Los de las casas de los vecinos son decorado.
- **Bolsa:** ahora caben cinco de cada cosa (`Game.STACK`); sin ese límite un cofre no serviría. Lo que no cabe ni se compra ni se recoge. Una partida anterior con más no pierde nada.
- **Pantalla** (`ui.gd`): casillas con el dibujo de cada objeto, datos del protagonista a un lado y lo elegido al otro. La del cofre es la misma con dos bolsas.
- **Coste** a 2560x1440 con los animales (típica / 99 %, en ms): plaza 8,7 / 11,0; gallinas 11,4 / 12,9; sendero del sur 10,4 / 12,4; ciervos 8,6 / 10,7. No ha subido.
- El gallo no canta: las grabaciones libres encontradas no son CC0. Las voces de gallinas y cuervo están sin oír por nadie: se prepararon a ciegas.
- Pruebas: `test_animals.gd`, y añadidos en `test_inn.gd` (cofre) y `test_world.gd` (puertas). Capturas: `fauna.gd`, `zoo.gd`, `doors.gd` y `bag.gd`.

### El Bosque Profundo, parte 1: la tierra

Hecho el 31 de diciembre de 2026, a falta de que lo pruebe quien dirige el juego.

- **Dónde:** el desfiladero ya no termina en la niebla; sale a un bosque de unos 150 m de ancho y 260 de largo, sin cortes ni pantalla de carga. Se llega tras sanar el árbol y abrir las raíces.
- **Qué hay:** un camino de unos 300 m; un claro con un campamento encendido y sin nadie, con cofre; un barranco que solo es suave donde lo cruza el camino, y un claro final con ruinas. 77 abetos gigantes (hasta tres veces los del Susurro), 13 criaturas (cuatro sueltas, que desde la parte 2 son ciervos marchitos, y tres grupos de tres), 11 animales y 8 objetos.
- **Límites:** montañas con bosque por todos lados, sin muros invisibles. `test_world.gd` comprueba que no se sale, y `climb_deep.gd` lo intenta saltando. La primera versión se podía escalar por un sitio: por eso el pie de las paredes mide 14 m.
- **Cómo se genera:** `deep_land()`, `deep_floor()` y `deep_forest()` en `tools/world.gd`, con sus propios números al azar: en el primer valle no se ha movido nada. El mapa cubre las dos regiones.
- **Color:** `DEEP` en `grading.gd`, más frío y con menos luz de relleno.
- **Coste** a 2560x1440 (`deep_cost.gd`, imagen típica / 99 % por debajo de, en ms): camino 10,2 / 13,5; campamento 10,1 / 13,4; ruinas 9,9 / 11,9. El Bosque del Susurro da 13,0 / 15,4 en la misma medida. Al mirar desde las ruinas hacia el sur salió una sola imagen de 65 ms.
- **De paso:** los ciervos asustados podían subir por la pared de la cascada y quedarse allí clavados, o meterse en un tronco. Corregido en `animal.gd`.
- El campamento sin nadie pasó a ser Raigal en la parte 3.

### El Bosque Profundo, parte 2: el ciervo marchito

Hecho el 31 de diciembre de 2026, a falta de que lo pruebe quien dirige el juego. Que sea un ciervo y cómo pelea es propuesta mía: quien dirige el juego pidió solo «el enemigo propio».

- **Cómo pelea** (`withered_stag.gd`, medidas al principio): ve a 17 m, se acerca, avisa 0,85 s y embiste recto a 13 m/s. La embestida quita 2; la cornada, de cerca, 1. Tras la cornada se aleja para volver a embestir. Aguanta 9 y deja 40 de luz.
- **Cómo se le gana:** si choca con un árbol, una roca o una columna queda aturdido 2,6 s. Un golpe durante el aviso lo frena; ya lanzado, solo un golpe fuerte (el tercero de la serie o el tajo de luz).
- **Dónde:** cinco, en `deep_floor()` de `tools/world.gd`. Cuatro ocupan el sitio de las criaturas sueltas y el quinto está en las ruinas.
- **Cuerpo:** `stag()` en `tools/characters.gd` lo saca del mismo ciervo de los animales, vez y media más grande, con piel de corteza, cráneo y raíces. Los movimientos nuevos (`STAG_MOVES`) son los del ciervo vivo con el cuello y la cabeza doblados. Se rehace solo con `characters.gd -- stag`.
- **Sonidos:** reutiliza los de la bestia y las criaturas en otro tono. Nadie los ha oído todavía.
- **Coste** a 2560x1440 en las ruinas (`stag_cost.gd`, típica / 99 %, en ms): 9,3 / 12,0 sin él y 9,0 / 11,8 atacando, con una sola imagen de 33 ms.
- Lo comprueba `test_stag.gd`. Capturas: `stag.gd`.

### La pesca

Hecha el 1 de enero de 2027. Pedida por quien dirige el juego: «un pequeño minijuego de pesca que te dé como resultado un ítem pez, que ya veremos más adelante para qué sirve», «básicamente como el de Stardew Valley».

- **Cómo va:** en la orilla del lago o de la poza sale «Pescar» (E). Se lanza, pica entre 2 y 6 s después, hay un segundo para tirar y empieza la pelea: mantener pulsado (E, clic o Espacio) sube el recuadro, soltar lo baja, y hay que tener al pez dentro. No se ofrece con un enemigo a menos de 11 m ni con cinco peces en la bolsa.
- **Dónde está:** `fishing.gd` (nodo `Fishing` del jugador; los números de la pelea, arriba del todo), `fishing_bar.gd` (la barra) y `fish` en `ITEMS` de `game.gd`. El modelo sale de `props.gd -- fish`.
- **Dificultad:** en simulación, con 0,27 s de reflejos se gana cerca del 90 %; sin pulsar, el 3 %, y sin soltar, el 10 %. Falta probarla a mano: `ZONE` (más grande, más fácil), `DART` (velocidad del pez), `GAIN` y `LOSS`.
- **Por decidir:** para qué sirve el pez. Lleva `keepsake`, que impide usarlo; quitárselo y darle `heals`, `price` o lo que toque.
- **De paso:** Mateo ya no dice que los peces no pican, sino que pican poco.
- **Propuesto, sin que se pidiera:** también en la poza, tener que tirar cuando pica, y que la caña aparezca solo al pescar.
- El chapoteo (`splash`) está hecho con el río y una burbuja; nadie lo ha oído todavía. Lo comprueba `test_fishing.gd`. Capturas: `fishing.gd`, en `project-zenith-recursos/scripts`.

### El Bosque Profundo, parte 3: Raigal y Hedra

Hecho el 1 de enero de 2027. Quien dirige el juego pidió seguir; **el pueblo, los nombres, las frases y el carácter de Hedra son propuesta mía**, a falta de su visto bueno.

- **Raigal:** cinco casas de piedra con musgo en el tejado, alrededor del fuego que ya había. En las cinco se entra y cada una está amueblada según quién vive en ella. Cofre, mesa de resina, caldero, leñera y armero.
- **Hedra** (`hedra.gd`, `hedra.tscn`): hace lo mismo que Alba, con el mismo código (`_offer()` en `npc.gd`). Si se descansa con ella, allí se despierta al caer o al abrir la partida (`at_raigal` y `rest_place()` en `game.gd`).
- **Cómo se llega:** con el desfiladero abierto, el objetivo es «Busca a la guardiana del Bosque Profundo» y el rombo del minimapa la señala, hasta hablar con ella (`met_hedra`).
- **Vecinos:** Roi, leñador; Antía, resinera (aceite); Maruxa, cocinera (guiso y manzanas); Brais, vigía, que cuenta cómo se vence al ciervo; Fiz, que recuerda a los que velaban los árboles, y Noa, rastreadora, hermana de Roi. En `villager.gd`, con `raigal = true`: el árbol del valle no les cambia las frases. Las de cuando sane el suyo ya están escritas, para la parte 4.
- **Lo que queda abierto a propósito:** el árbol está hundido bajo las ruinas y Hedra aún no sabe cómo se llega. Es el enganche para la parte 4.
- **Se movieron** dos ciervos, un grupo de criaturas y un aceite para que nada alcance el pueblo. En el primer valle no ha cambiado nada.
- **Cómo se genera:** `RAIGAL` y `raigal_village()` en `tools/world.gd`; casas y muebles, con `props.gd -- homes`; las personas, con `raigal.sh`, en `project-zenith-recursos/scripts`, que solo toca a esas siete. `characters.gd` sin nombres rehace a todos, y el `hero.glb` de `people/` es más viejo que el prota actual.
- **Coste** a 2560x1440 (típica / 99 %, en ms): entrada 9,9 / 12,0; fuego 8,6 / 11,0; salida 12,1 / 13,7. La plaza de la aldea da 10,4 / 11,9 en la misma medida.
- **De paso:** con la espalda contra una pared, la cámara veía la cabeza del prota por dentro, también en las casas de la aldea. Ahora, tan cerca, no se dibuja (`HIDE` en `camera_rig.gd`).
- Lo comprueban `test_raigal.gd`, `test_village.gd` y `test_world.gd`. Capturas: `raigal.gd` y `lineup.gd`.

### El mapa grande

Hecho el 1 de enero de 2027. Quien dirige el juego pidió que el mapa fuera «ampliable y recorrible con el ratón o teclas».

- **Cómo va:** se abre con M o desde la pausa, centrado en el protagonista, con el norte arriba y el juego parado. Se recorre arrastrando o con WASD y las flechas, y se amplía con la rueda (hacia el puntero) o con Q y R. Se cierra con M, Tab o Esc.
- **Qué enseña:** lo mismo que el minimapa más los nombres de los sitios. La misión, si cae fuera, se queda en el borde.
- **Decidido sin que se pidiera:** no salen los enemigos, y el Bosque Profundo no aparece hasta abrir el desfiladero.
- **Dónde está:** `world_map.gd`, sobre `minimap.gd`; arriba del todo, los nombres (`PLACES`) y los límites (`FARTHEST`, `NEAREST`). Lo abre `world_map()` en `ui.gd`.
- Lo comprueba `test_map.gd`, con ratón y teclas simulados; falta probarlo a mano. Capturas: `map_look.gd`, en `project-zenith-recursos/scripts`.

## Revisión del 27 de diciembre de 2026

Los fallos se comprobaron con el juego en marcha, salvo donde se dice otra cosa. Los marcados se arreglaron el 29 de diciembre (`7619964`). Los números de línea son los del día 27.

**Hay que arreglar**

- [x] **1. Opciones bloqueadas que se compran con la E** (`ui.gd:501`). El ratón o las flechas señalan una opción en gris y la E la pulsa. Con 3 de luz se duerme en la taberna y quedan −7; con 0, Alba cura del todo y anuncia «Vigor aumentado» sin subir nada. Arreglo probado: añadir `and not get_viewport().gui_get_focus_owner().disabled`.
- [x] **2. La partida vieja se borra antes de lo que dice el aviso** (`ui.gd:719`, `npc.gd:50`). Dice «cuando descanses», pero también se guarda al hablar con Alba por primera vez. Arreglo: que diga «La partida guardada se perderá».
- [x] **3. Cerrar un diálogo con clic da un espadazo, y la rueda del ratón salta frases** (`ui.gd:493`). Arreglo probado: atender solo al botón izquierdo y al soltarlo, `event.button_index == MOUSE_BUTTON_LEFT and not event.pressed`.
- [x] **4. El puntero se queda visible al empezar a jugar**, hasta el primer clic (`_start()`, `ui.gd:741`). Arreglo: llamar a `_point()` después de `full_screen = false`. Comprobado en el estado del juego, no en pantalla.
- [x] **5. Si falla el último paso de guardar, no avisa** (`save()`, `game.gd:207`). Arreglo probado: si `rename_absolute` no devuelve `OK`, mostrar el aviso que ya existe.

**Conviene arreglar**

- [x] **6. La pausa del golpe final al jefe se corta** (`hit_stop()`, `game.gd:257`): dura 4 imágenes en vez de 21, porque la pausa corta del espadazo cancela la larga. Arreglo probado: que mande la más larga y que solo la última devuelva el tiempo a su ritmo.
- [x] **7. Ninguna prueba abre la pantalla de título ni pulsa la E sobre una opción bloqueada.** Por eso no se vieron el 1, el 4 y el 12. Sin ventana, Godot no dice si el puntero está capturado: el 4 hay que mirarlo jugando.
- [x] **8. Las pruebas escriben en los ajustes de verdad** (`ajustes.cfg`; `game.gd:239` y `251`). Hoy guardan los mismos valores. Arreglo: otro archivo en las pruebas, como con la partida.
- [x] **9. Cerrar la ventana con la X no guarda.** Visto en el código, sin reproducir. Arreglo: guardar al cerrar, solo si se está jugando y con vida. Al dormir o cruzar una puerta tampoco se guarda: vale la partida anterior.
- [ ] **10. Effekseer y Voxel Tools no se usan** y ocupan 283 de los 341 MB de `addons/`. **Por decidir:** la regla protege los archivos de otros sistemas; falta saber si vale también para complementos enteros sin uso. Borrarlos no encoge el historial de Git.

**Estaría bien**

- [x] **11. Tab abre el inventario pero no lo cierra** (`ui.gd:479`): salta entre botones. Arreglo: atender esa tecla en `_input`.
- [x] **12. Doble clic en «Continuar» carga el valle dos veces.** Arreglado de otra manera: los botones se desactivan mientras se oscurece, porque pulsar «Ajustes» en ese momento también dejaba el menú a medias.
- [x] **13. Una criatura hiere a quien está 60 m más abajo, en la taberna** (`enemy.gd:42`): mide la distancia sin la altura. Difícil que pase: la más cercana empieza a unos 100 m. Arreglado con la distancia completa, sin que frenen en las cuestas. Al revés sigue igual: la espada (`_strike()`, `player.gd`) mide sin la altura. Visto en el código, sin reproducir.
- [ ] **14. Sobra código:** `reach_check()` en `tools/world.gd` (ya lo comprueba `test_world.gd`), el sonido `crash` y doce animaciones (`jog`, `slash`, `punch`, `cast`, `kneel`, `stroll`, `hold`, `interact`, `drink`, `water`, `throw`, `knockback`).

**Detalles menores:** no se recuerda la pantalla completa; Esc no hace nada en «¿Empezar de nuevo?»; dormir dos veces seguidas dice que la vida máxima aumenta y no lo hace; los colores de los botones están escritos dos veces en `_theme()`; 69 KB de recursos sin usar en `props/` (estandarte, taburete, hiedra y algunos materiales).

**Para repetirlo:** `audit.gd` (1 a 3, 5, 6, 11 y 13) y `audit_title.gd` (4 y 12), en `project-zenith-recursos/scripts`. Usan la partida de prueba, y al principio de cada uno pone qué debe salir; el 29 de diciembre salió todo.

```sh
godot --headless --fixed-fps 60 --path . --script ../project-zenith-recursos/scripts/audit.gd
```

**Sin revisar:** `tools/people.py` y `tools/bake_plants.py`; el resto de `tools/`, por encima. No se abrió el juego en pantalla ni se volvió a medir la fluidez.

## Lo que ha pedido quien dirige el juego

Reglas que valen para todo lo que se haga:

- 3D y realista; nada de aspecto infantil ni zonas pequeñas.
- El protagonista lleva el **traje azul** (definitivo), es fuerte y va erguido. Con cuello visible y sin el pecho hundido (31 de diciembre de 2026): lo dan las medidas del cuello en `tools/cast.py` y `swell()` en `tools/people.py`.
- La aldea debe sentirse viva: gente, comercios, casas habitadas.
- El pueblo no puede quedar con un vacío detrás: siempre montaña, cascada o bosque, y sin muro: se tiene que poder andar por ahí (31 de diciembre de 2026).
- Lo que funcione se guarda en un commit. Subirlo a GitHub, solo si se pide.
- Todo lo que se hace se anota en este diario.
- Los archivos de `addons/` para otros sistemas que no son Windows no se borran.

## Historial

| Commit | Qué se hizo |
|---|---|
| `f05f114` a `d7eba84` | Proyecto base, combate con un enemigo, complementos Terrain3D, Effekseer y Voxel Tools |
| `e7451b7`, `94bae13` | El valle: misión, árbol de luz, esquiva, cámara y jefe. Diseño escrito |
| `21d066d` | Personajes en 3D, sensación de golpe, menús, descanso y guardado |
| `b97964b` a `6b780bd` | Escenario realista y aldea viva; arreglos de menús |
| `dc0cdf3` | Inventario, objetos y taberna en la que se entra y se duerme |
| `1381c16`, `4849634` | Sonidos grabados, texturas escaneadas y techo de la taberna más alto |
| `762d634` | Personas y criaturas con cuerpo y cara realistas |
| `1120a09` | Labios que hablan, expresiones y hierba integrada en el suelo |
| `b399405` | Vuelve el traje azul; arreglos de ropa, capucha y cámara de diálogo |
| `b2b6682` | Vida en porcentaje, teclas de uso rápido y minimapa |
| `38e81b2` | Espaldas rectas y objetos que se usan en marcha |
| `7c84b7f` | Protagonista más fuerte; correas y hombrera en su sitio |
| `58951fa` | Sin chepa en ninguna animación; espada pegada a la espalda |
| `f23f227` | Este diario y `tools/test.sh` |
| `c614e6c` | Camino hasta cada puerta; siete casas abiertas y amuebladas según quién vive en ellas; los que se sientan, bien sentados; colisiones con la forma de cada objeto |
| `7619964` | Doce arreglos de la revisión: opciones bloqueadas, clics, guardado, pausa del golpe final; prueba del título |
| `fe98e4e` | El bosque nuevo: árboles, hierba y plantas escaneados; mapa redibujado |
| `c42e553` | Segunda vuelta del bosque: ramas completas, más plantas, sin apariciones de golpe |
| `28ac140` | Luz y niebla: aire limpio, bruma en el bosque y el lago, sombras sin puntos |
| `479437c` | Reflejo del lago, color por zonas, velas, vetas, bruma del templo, guijarros y sombras de contacto |
| `e778db6` | Partículas en el aire y en las acciones, salto, zoom con la rueda y plantas pegadas a las laderas |
| `148419f` | Muchas menos partículas |
| `d7af6c3`, `f08004a` | Diseño del primer poder; el tajo de luz y su carga |
| `acc9bad` | README al día, con capturas en `docs/images` |
| `fd0056b` | Tocar el árbol, el recuerdo y la entrega del tajo |
| `c988679` | El desfiladero, las raíces gruesas y los grupos de enemigos |
| `3d6271e` | El bosque, la cascada y la montaña detrás de la aldea |
| `eb7bf7e` | Fuera el muro del sur: sendero hasta la cascada y poza en la que se entra |
| `fd76fa3` | Cuello visible y pecho lleno en el protagonista |
| `1dee216` | Animales, puertas que se abren y se cierran, cofres e inventario nuevo |
| `2675024` | El Bosque Profundo, parte 1: la tierra |
| `c5876ee` | El Bosque Profundo, parte 2: el ciervo marchito |
| `f3cf4d4` | El editor ya no cambia el formato de las texturas del suelo |
| `4622b63` | La pesca |
| `6f45c24` | El Bosque Profundo, parte 3: Raigal y Hedra |
| siguiente | Mapa grande |

## Cómo se trabaja

**Jugar:** abrir `project.godot` con Godot 4.8 y pulsar F5.

**Pruebas:** `sh tools/test.sh` (cerca de un minuto). Cada una usa su propia partida (`prueba_….json`) y nunca tocan la de verdad.

**Texturas del suelo:** todas deben tener el mismo formato o el terreno falla. Sus `*_normal.webp.import` llevan `compress/normal_map=2` (sin detección): con `0`, el editor cambia el formato por su cuenta al abrir el proyecto.

**Casi todo se genera.** `models/`, `sounds/`, `props/`, `terrain/` y `main.tscn` salen de los programas de `tools/`: lo que se cambie a mano en ellos se pierde.

| Para cambiar… | Se edita | Y se ejecuta |
|---|---|---|
| Dónde está cada cosa en el valle | `tools/world.gd` | `world.gd` y `map.gd` |
| Quién vive en cada casa y su camino | `HOMES` y `RAIGAL` en `tools/world.gd` | `world.gd` y `map.gd` |
| Forma y fotos de árboles y plantas | `tools/bake_trees.py` (Blender) | `bake_trees.py` con su nombre, `props.gd -- textures`, importar y `props.gd -- nature` |
| Color, tamaño y distancia de las plantas del suelo | `UNDERGROWTH` en `tools/props.gd` | `props.gd -- nature`; si cambia la distancia, también `world.gd` |
| Cuántas plantas hay y dónde | `scatter()` en `tools/world.gd` | `world.gd` y `map.gd` |
| Luz, niebla y cielo | `tools/world_head.txt`; el color de la niebla, en `light_tree.gd` | `world.gd` |
| Color de cada zona | `grading.gd` | Nada |
| Casas, muebles, objetos, colores de las plantas | `tools/props.gd` (muebles de cada vecino: `homes()`) | `props.gd`; `world.gd` si cambian sitios |
| Cuerpo, cara y ropa de alguien | `tools/cast.py` | `people.py` y `characters.gd` con su nombre |
| Animaciones y postura | `tools/characters.gd` | `characters.gd` |
| El ciervo marchito | `stag()` y `STAG_MOVES` en `tools/characters.gd` (cuerpo), `withered_stag.gd` (conducta) | `characters.gd -- stag` |
| Animales | `tools/animals.py` (modelos), `animal.gd` (conducta), `animals()` en `tools/world.gd` (sitios) | `animals.py`; `world.gd` si cambian sitios |
| Sonidos | `tools/sounds.py` | `sounds.py` |
| Frases, precios, misión | `villager.gd`, `npc.gd`, `hedra.gd`, `game.gd` | Nada |

Las órdenes exactas están en `tools/build.sh`.

**Recursos descargados.** Los programas de `tools/` leen los paquetes originales (unos 5 GB, todos CC0), que no están en el repositorio. Hay una copia en la carpeta `project-zenith-recursos`, al lado de esta:

| Variable | Carpeta |
|---|---|
| `PACKS` y `SOUNDS` | `project-zenith-recursos/dl` |
| `CARDS` | `project-zenith-recursos/cards` |
| `PEOPLE` | `project-zenith-recursos/people` |

En `project-zenith-recursos/scripts` están los programas sueltos para hacer capturas y medir. Sin esa carpeta el juego funciona igual, pero no se puede regenerar.

**Imágenes del README:** `docs/images`. Se repiten con `readme.gd` (y `recuerdo.jpg`, con `memory.gd`), en esa misma carpeta de programas; al principio pone cómo. `docs/.gdignore` evita que Godot las meta en el juego.

## Trampas ya conocidas

- El juego se abre siempre en silencio al probarlo: `--audio-driver Dummy`. Lo pidió quien dirige el juego.
- Con la ventana detrás de otra, la tarjeta baja de velocidad y el juego se queda en 30 imágenes por segundo: se mide con ella delante (`render_run.gd`, `render_cost.gd`).
- La capa 2 es lo que el espejo del lago no debe ver: el agua y el filtro del templo.
- `props.gd` cambia identificadores en unos 100 archivos aunque no cambie nada: se guardan solo los que tocan y el resto se devuelve con `git checkout`.
- `region_size` de Terrain3D no se pone nunca en la escena: rompe el terreno.
- MSAA apagado; se usa SMAA.
- Los interiores de la taberna están 60 m bajo el valle (`Game.UNDERGROUND`).
- Borrar al jefe en una prueba sana el árbol: se guarda la partida y llegan los grupos del bosque, que matan al jugador una de cada diez veces. `test_world.gd` lo deja quieto.
- Cada prueba guarda en un archivo con su nombre, así que van varias a la vez. La misma dos veces a la vez, no.
- Un error de programa en Godot no cambia el código de salida: hay que buscar `SCRIPT ERROR` en el registro.
- Se mide la fluidez con el juego cerrado; con otra ventana abierta el dato no vale. Referencia: aldea 4,6 ms, dentro de una casa 3,9 ms y taberna 3,5 ms por imagen.
- Fluidez por zonas a 1920x1080 (27 de diciembre de 2026, media / peor imagen en ms; el límite para 60 imágenes por segundo es 16,6): pueblo 4,4 / 11,3; mercado 4,4 / 6,5; lago 4,6 / 29,9; bosque 6,6 / 8,8; templo 4,4 / 6,2; combate 4,5 / 7,1. Se repite con `load.gd`, en `project-zenith-recursos/scripts`.
- Con el paquete de animaciones, el pecho sale doblado hacia delante: `straighten()` lo corrige en `tools/characters.gd`. Los marchitos se quedan encorvados a propósito.

- Godot mide la distancia de cada versión de un árbol al centro de su caja: las tres llevan la misma (`custom_aabb`), o a cierta distancia no se vería ninguna. Lo comprueba `test_world.gd`.
- Terrain3D enseña lo que siembra por cuadros de 32 m, según la distancia al centro del cuadro: su alcance en `world.gd` tiene que pasar en 23 m de la distancia a la que la planta ya ha encogido del todo.
- A las plantas no se les piden las versiones ligeras automáticas de Godot: borran hojas y ramas enteras. `commit(…, false)`.
- Blender (EEVEE) no hace caso a la proporción del píxel: las fotos se hacen con píxeles cuadrados y luego se ajustan.
- Las imágenes de 16 bits de Poly Haven llegan a Blender en color lineal: hay que convertirlas, o las hojas salen casi negras.
- En `tools/props.gd` las plantas gastan números al azar: después se fija `rng.state` para que raíces y ruinas no cambien de sitio.
- Las casas de la aldea se pisan de verdad, sin cambio de escena; solo la taberna está bajo el valle.
- El jugador se atasca si al final de una escalera hay menos de un metro de rellano.
- Las colisiones se sacan de la malla con `fitted()`. Sin `max_concavity` bajo, Godot las deja en un solo bloque y aparecen paredes invisibles.
- Las raíces del templo solo frenan al jugador (capa 3); las criaturas las atraviesan a propósito.

## Defectos conocidos

- Un ciervo perseguido hasta un rincón de las rocas titubea y deja acercarse. En campo abierto se queda a más de 11 m.
- Al llegar al lago hay un tirón de una sola imagen (30 ms). Parece la primera carga de esa zona; la causa no está comprobada.
- Las casas están vacías de gente: sus dueños pasan el día fuera.
- Los libros de Aldara son todos del mismo color pálido.
- La colisión de las raíces es aproximada: bajo algún arco no se puede pasar.
- En guardia, el pantalón atraviesa un poco la rodillera y hay una mancha oscura en el faldón de la túnica.
- Sin capucha, al protagonista se le ve un trocito de cuero cabelludo en la coronilla.
- Costura más clara en los pantalones de Tobar y Mateo.
- Comer no tiene sonido propio.
- `models/` pesa 77 MB.
- `tools/build.sh` no se ha ejecutado nunca entero, solo por partes.
