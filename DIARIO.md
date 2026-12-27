# Diario de Project Zenith

Para cerrar una sesión y seguir otro día sin perder nada. Lo primero que hay que leer al volver, y lo último que se actualiza al terminar.

- Qué es el juego y qué se ha decidido: [DISENO.md](DISENO.md)
- Cómo se juega: [README.md](README.md)
- Qué cambió exactamente en cada paso: `git log`

## Dónde estamos

**Rama:** `valle-de-alba`, subida a GitHub. `main` sigue en el primer combate (`d47dd6b`): falta juntarla cuando se decida.

**Hecho:** la primera región se juega de principio a fin: aldea con vecinos, tiendas y casas en las que se entra, taberna, lago, bosque y templo con su jefe.

**En curso:** nada a medias (27 de diciembre de 2026).

**Siguiente, propuesto y sin empezar:**

- Primer poder del árbol y salida hacia el bosque profundo (segunda región)
- Segundo tipo de enemigo
- Música
- Versión web. Probado el 27 de diciembre de 2026 en el PC con el motor gráfico de los navegadores (`--rendering-method gl_compatibility`), todavía no en un navegador:
  - El juego arranca, y Terrain3D y Effekseer traen versión web. Voxel Tools no, pero no se usa.
  - Las plantas salen blancas: `leaves.gdshader` usa `textureQueryLod`, que ahí no existe.
  - Se pierden la niebla volumétrica, el suavizado de bordes SMAA, el desenfoque de las conversaciones y la luz bajo la piel; la luz general sale más dura.
  - Las texturas importadas ocupan unos 450 MB: hay que reducirlas para que cargue en un tiempo razonable.
  - En el PC el juego usa hasta 1,3 GB de memoria de vídeo: es mucho para un navegador.
  - Faltan la configuración de exportación y las plantillas de exportación de Godot.
  - Pendiente de decidir: descargar las plantillas y preparar una versión de prueba.

## Lo que ha pedido quien dirige el juego

Reglas que valen para todo lo que se haga:

- 3D y realista; nada de aspecto infantil ni zonas pequeñas.
- El protagonista lleva el **traje azul** (definitivo), es fuerte y va erguido.
- La aldea debe sentirse viva: gente, comercios, casas habitadas.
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

## Cómo se trabaja

**Jugar:** abrir `project.godot` con Godot 4.8 y pulsar F5.

**Pruebas:** `sh tools/test.sh` (unos 20 segundos). Usan su propia partida (`prueba.json`) y nunca tocan la de verdad.

**Casi todo se genera.** `models/`, `sounds/`, `props/`, `terrain/` y `main.tscn` salen de los programas de `tools/`: lo que se cambie a mano en ellos se pierde.

| Para cambiar… | Se edita | Y se ejecuta |
|---|---|---|
| Dónde está cada cosa en el valle | `tools/world.gd` | `world.gd` y `map.gd` |
| Quién vive en cada casa y su camino | `HOMES` en `tools/world.gd` | `world.gd` y `map.gd` |
| Casas, muebles, árboles, objetos | `tools/props.gd` (muebles de cada vecino: `homes()`) | `props.gd`; `world.gd` si cambian sitios |
| Cuerpo, cara y ropa de alguien | `tools/cast.py` | `people.py` con su nombre y `characters.gd` |
| Animaciones y postura | `tools/characters.gd` | `characters.gd` |
| Sonidos | `tools/sounds.py` | `sounds.py` |
| Frases, precios, misión | `villager.gd`, `npc.gd`, `game.gd` | Nada |

Las órdenes exactas están en `tools/build.sh`.

**Recursos descargados.** Los programas de `tools/` leen los paquetes originales (unos 3,5 GB, todos CC0), que no están en el repositorio. Hay una copia en la carpeta `project-zenith-recursos`, al lado de esta:

| Variable | Carpeta |
|---|---|
| `PACKS` y `SOUNDS` | `project-zenith-recursos/dl` |
| `CARDS` | `project-zenith-recursos/cards` |
| `PEOPLE` | `project-zenith-recursos/people` |

En `project-zenith-recursos/scripts` están los programas sueltos para hacer capturas y medir. Sin esa carpeta el juego funciona igual, pero no se puede regenerar.

## Trampas ya conocidas

- `region_size` de Terrain3D no se pone nunca en la escena: rompe el terreno.
- MSAA apagado; se usa SMAA.
- Los interiores de la taberna están 60 m bajo el valle (`Game.UNDERGROUND`).
- Las pruebas que guardan partida no pueden ir a la vez: comparten archivo. `tools/test.sh` ya las pone en fila.
- Un error de programa en Godot no cambia el código de salida: hay que buscar `SCRIPT ERROR` en el registro.
- Se mide la fluidez con el juego cerrado; con otra ventana abierta el dato no vale. Referencia: aldea 4,6 ms, dentro de una casa 3,9 ms y taberna 3,5 ms por imagen.
- Fluidez por zonas a 1920x1080 (27 de diciembre de 2026, media / peor imagen en ms; el límite para 60 imágenes por segundo es 16,6): pueblo 4,4 / 11,3; mercado 4,4 / 6,5; lago 4,6 / 29,9; bosque 6,6 / 8,8; templo 4,4 / 6,2; combate 4,5 / 7,1. Se repite con `load.gd`, en `project-zenith-recursos/scripts`.
- Con el paquete de animaciones, el pecho sale doblado hacia delante: `straighten()` lo corrige en `tools/characters.gd`. Los marchitos se quedan encorvados a propósito.

- Las casas de la aldea se pisan de verdad, sin cambio de escena; solo la taberna está bajo el valle.
- El jugador se atasca si al final de una escalera hay menos de un metro de rellano.
- Las colisiones se sacan de la malla con `fitted()`. Sin `max_concavity` bajo, Godot las deja en un solo bloque y aparecen paredes invisibles.
- Las raíces del templo solo frenan al jugador (capa 3); las criaturas las atraviesan a propósito.

## Defectos conocidos

- Al llegar al lago hay un tirón de una sola imagen (30 ms). Parece la primera carga de esa zona; la causa no está comprobada.
- Las casas están vacías de gente: sus dueños pasan el día fuera.
- Las puertas de las casas están siempre abiertas; no se cierran.
- Los libros de Aldara son todos del mismo color pálido.
- La colisión de las raíces es aproximada: bajo algún arco no se puede pasar.
- En guardia, el pantalón atraviesa un poco la rodillera y hay una mancha oscura en el faldón de la túnica.
- El cuello de cuero roza la mandíbula del protagonista.
- Costura más clara en los pantalones de Tobar y Mateo.
- Comer no tiene sonido propio.
- `models/` pesa 77 MB.
- `tools/build.sh` no se ha ejecutado nunca entero, solo por partes.
