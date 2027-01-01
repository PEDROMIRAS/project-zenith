# project-zenith

RPG de acción en 3D hecho con Godot 4.8. Un guardián sin memoria recorre el mundo para devolver la vida a los árboles de luz que un dios olvidado está marchitando.

![Pantalla de título, con la aldea al atardecer](docs/images/titulo.jpg)

**Estado (1 de enero de 2027):** la primera región, el valle de Alba, se juega de principio a fin: aldea, lago, bosque y templo con su jefe. Al sanar el árbol se consigue el primer poder, un tajo de luz, que abre el desfiladero hacia la segunda región, el Bosque Profundo. De ella están hechos la tierra, que se puede recorrer entera, un enemigo propio y el pueblo con su guardiana; aún no tiene árbol ni jefe.

## El valle de Alba

| | |
|---|---|
| ![Plaza de la aldea con vecinos y casas](docs/images/aldea.jpg) | ![Lago que refleja el bosque](docs/images/lago.jpg) |
| **La aldea.** Vecinos con oficio y rutina, tiendas y casas en las que se entra. | **El lago.** El agua refleja el valle. |
| ![Bosque con bruma y sol entre los árboles](docs/images/bosque.jpg) | ![Interior de la taberna](docs/images/taberna.jpg) |
| **El bosque.** Árboles y plantas hechos a partir de escaneos reales. | **La taberna El Rescoldo.** Se come, se duerme y se sueña. |

Detrás de la aldea, un sendero cruza el bosque hasta una cascada en la que se puede entrar, y la montaña cierra el valle:

![El protagonista ante la poza de la cascada, al pie de un cortado](docs/images/cascada.jpg)

El valle tiene vida propia: ciervos, conejos, gallinas, cuervos, peces y mariposas, que se apartan si te acercas:

| | |
|---|---|
| ![Gallinas que picotean en el camino junto al campo](docs/images/gallinas.jpg) | ![Cuervos posados en la valla del trigo](docs/images/cuervos.jpg) |

En el lago y en la poza de la cascada se puede pescar:

![El protagonista con la caña a la orilla del lago, junto a la barra con el pez](docs/images/pesca.jpg)

Alrededor del árbol enfermo la tierra está marchita. Al derrotar a la bestia que lo guarda, recupera el color:

| Antes | Después |
|---|---|
| ![Templo marchito, morado y con niebla](docs/images/templo_marchito.jpg) | ![El mismo templo sanado, con el árbol dorado](docs/images/templo_sanado.jpg) |

Al tocar el árbol sanado vuelve un recuerdo de quién era el protagonista, y con él su primer poder:

![El protagonista, de guardián, alza la espada encendida ante el árbol](docs/images/recuerdo.jpg)

Detrás del templo, unas raíces que el acero no corta cierran la salida del valle. El tajo de luz las abre:

![Raíces negras que cierran el paso entre dos paredes de roca](docs/images/desfiladero.jpg)

## El Bosque Profundo

Al otro lado del desfiladero, sin cortes, empieza un bosque mucho más viejo y oscuro. El camino pasa por Raigal, el pueblo de los leñadores, cruza un barranco y termina en unas ruinas:

| | |
|---|---|
| ![El camino entra en un bosque con bruma, al pie de una pared de roca](docs/images/bosque_profundo.jpg) | ![Columnas en ruinas en un claro lleno de helechos](docs/images/ruinas.jpg) |

En Raigal viven siete personas alrededor de un fuego que nunca se ha apagado. Lo guarda Hedra, más vieja que Alba y bastante menos amable:

| | |
|---|---|
| ![Casas de piedra con tejados de musgo y luz en las ventanas, entre abetos](docs/images/raigal.jpg) | ![Hedra, de verde oscuro y pelo gris, junto al fuego](docs/images/hedra.jpg) |

Entre los abetos vive el ciervo marchito, que embiste con la cornamenta por delante:

![El protagonista ante un ciervo enorme con el cráneo al aire y raíces en el lomo](docs/images/ciervo.jpg)

## Combate y conversaciones

| | |
|---|---|
| ![Golpe de espada contra dos criaturas](docs/images/combate.jpg) | ![La bestia del templo, con cráneo de ciervo](docs/images/bestia.jpg) |
| **Combate.** Tres golpes encadenados, voltereta y salto. | **La bestia del templo.** Tres ataques, y se enfurece con media vida. |
| ![Arco de luz lanzado con la espada](docs/images/tajo.jpg) | ![Primer plano de Alba hablando](docs/images/alba.jpg) |
| **El tajo de luz.** Lo da el árbol y se carga peleando. | **Conversaciones.** Labios que siguen las palabras y expresión propia. |

## Cómo jugar

1. Instala [Godot 4.8](https://godotengine.org/download).
2. Importa `project.godot` desde Godot y pulsa F5.

Probado en Windows con una RTX 3070 Ti: unas 60 imágenes por segundo o más a 2560x1440. Todavía no hay versión descargable ni web.

| Tecla | Acción |
|---|---|
| WASD o flechas | Moverse |
| Ratón, Q y R | Girar la cámara |
| Rueda del ratón | Acercar o alejar la cámara |
| Clic izquierdo o J | Atacar; mantén o repite para encadenar tres golpes |
| Clic derecho o K | Mantener y soltar: tajo de luz, cuando se tiene |
| Espacio | Saltar |
| Mayús | Rodar: mientras ruedas no te pueden herir |
| F | Beber del frasco |
| 1 a 4 | Usar manzana, guiso, aceite o ámbar sin abrir el inventario |
| I o Tab | Inventario |
| M | Mapa: se arrastra o se recorre con WASD o las flechas, y se amplía con la rueda o con Q y R |
| E | Hablar, recoger, abrir y cerrar puertas, abrir cofres, pescar y continuar |
| Esc | Pausa, ajustes y controles |

Los enemigos brillan en dorado justo antes de golpear: rueda, o golpéalos antes para interrumpirlos. Al caer dejan luz, que sirve para mejorar. Descansar junto a Alba te cura, rellena los frascos y guarda la partida, pero las criaturas vuelven. Al cerrar la ventana también se guarda. Junto a Hedra, en Raigal, es igual. Si caes, despiertas donde descansaste por última vez y tu luz se queda donde caíste: si vuelves a caer antes de recogerla, la pierdes.

En los pueblos se gasta la luz:

| Vecino | Dónde | Mejora |
|---|---|---|
| Alba | Junto al fuego | Vigor: más vida |
| Tobar | Forja | Filo de la espada: más daño |
| Nerea | Botica | Frasco de savia: un trago más. Vende aceite para la espada |
| Iria | Carro del mercado | Amuleto: las criaturas sueltan más luz. Vende manzanas |
| Bruna | Taberna El Rescoldo | Vende guiso y alquila la cama |
| Hedra | Raigal, junto al fuego | Vigor, como Alba |
| Antía | Raigal, la mesa de la resina | Vende aceite para la espada |
| Maruxa | Raigal, el caldero | Vende guiso y manzanas |

Dormir en la taberna cura y guarda como el descanso con Alba, y además aumenta la vida máxima hasta que caigas. Desde entonces despiertas allí, hasta que descanses en otro sitio.

El minimapa gira con la cámara. Marca con un rombo dorado adónde lleva la misión, en claro a los vecinos, en rojo a los enemigos y en azul la luz que perdiste al caer; la tierra marchita se ve morada. El mapa grande (M) enseña lo mismo con el norte arriba, salvo a los enemigos; el Bosque Profundo no aparece en él hasta abrir el desfiladero.

![Mapa grande abierto sobre la aldea, con los vecinos y el nombre del sitio](docs/images/mapa.jpg)

En el valle hay objetos escondidos, y las criaturas sueltan alguno a veces. Usar uno lleva un momento, y puedes seguir corriendo mientras tanto: si te golpean antes, no se gasta, pero tampoco hace efecto.

Para pescar, acércate a la orilla del lago o de la poza y pulsa E. Cuando salga «!», tira con E, clic o Espacio antes de un segundo. Luego mantén pulsado para que suba el recuadro dorado y suelta para que baje: mientras el pez esté dentro, la barra de la derecha se llena; si se vacía, se suelta. Con un enemigo cerca no se puede, y un golpe lo corta. De momento, el pez solo se guarda.

En la bolsa caben cinco de cada cosa. Lo demás se guarda en un cofre: hay uno en la plaza, otro en el cuarto de la taberna y otro en Raigal, y los tres dan a las mismas cosas.

![Pantalla del cofre, con la bolsa a un lado y lo guardado al otro](docs/images/cofre.jpg)

En el templo duerme la bestia. A ella no se la interrumpe a golpes. Tiene tres ataques: un zarpazo, una embestida si te alejas y un golpe al suelo cuya onda se cruza rodando o se salta. Con media vida se enfurece: es más rápida y golpea el suelo dos veces. Si huyes, vuelve a dormirse y se cura.

Con la bestia vencida, acércate al árbol y tócalo: te da el tajo de luz, que atraviesa a los enemigos hasta 15 m. Tres golpes acertados cargan uno, y se guardan dos. Descansar los rellena. También corta las raíces que cierran el desfiladero, detrás del templo. A la vuelta, el bosque estará más vigilado: hay dos grupos de tres criaturas en el camino.

En el Bosque Profundo, el ciervo marchito embiste en línea recta y quita dos puntos de vida. Baja la cabeza y escarba antes de salir: un golpe en ese momento lo frena. Una vez lanzado, solo lo paran el tercer golpe de la serie o el tajo de luz. Lo mejor es ponerse delante de un árbol o una columna y apartarse en el último instante: si choca, queda aturdido más de dos segundos.

`models/`, `sounds/`, `props/`, `terrain/` y `main.tscn` se generan con `tools/build.sh` a partir de los paquetes descargados. Lo que cambies a mano en `main.tscn` se pierde al regenerarlo: la distribución del valle está en `tools/world.gd`.

El diseño completo del juego está en [DISENO.md](DISENO.md), y lo hecho, lo pendiente y cómo retomar el trabajo, en [DIARIO.md](DIARIO.md).

## Próximos pasos

- [x] Combate en tiempo real contra un tipo de enemigo
- [x] Un NPC con diálogo y una misión
- [x] Una primera zona con terreno propio
- [x] Árbol de luz y tierra marchita que recupera el color
- [x] Animaciones y esquiva del protagonista, cámara giratoria
- [x] Jefe del templo con animaciones y barra de vida
- [x] Personajes 3D con expresiones y labios que siguen el diálogo, combo de tres golpes, sonido y menús
- [x] Descanso, guardado, muerte con luz recuperable y mejoras
- [x] Escenario realista y aldea con vecinos, rutinas y tiendas
- [x] Inventario, objetos, interior de la taberna y sueños
- [x] Minimapa, uso rápido de objetos y vida en porcentaje
- [x] Bosque, luz y niebla nuevos; reflejos en el lago y color propio en cada zona
- [x] Salto, zoom con la rueda y partículas
- [x] Primer poder del árbol, el [tajo de luz](docs/superpowers/specs/2026-12-30-tajo-de-luz-design.md):
  - [x] El tajo y su carga
  - [x] Tocar el árbol para conseguirlo, y el recuerdo que despierta
  - [x] El desfiladero y los grupos de enemigos
- [x] Animales, puertas que se abren y se cierran, cofres e inventario nuevo
- [x] Bosque Profundo, parte 1: la tierra, con criaturas, animales y cosas que encontrar
- [x] Bosque Profundo, parte 2: el ciervo marchito, segundo tipo de enemigo
- [x] Bosque Profundo, parte 3: Raigal y su guardiana
- [x] Pesca
- [x] Mapa grande, que se amplía y se recorre
- [ ] Bosque Profundo, [parte 4](docs/superpowers/specs/2026-12-31-bosque-profundo-design.md#parte-4-lo-decidido): un antiguo guardián como jefe, el árbol en una caverna bajo las ruinas y el Impulso, segundo poder
- [ ] Música
- [ ] Versión web

## Prueba

```sh
godot --headless --import
sh tools/test.sh
```

## Licencias

- Código: [MIT](LICENSE)
- Personas y criaturas (`models/`, hechas con `tools/people.py`): cuerpos, caras, pieles, pelo y ropa de [MakeHuman](https://static.makehumancommunity.org) (datos de MPFB y paquetes de la comunidad, solo los CC0); telas de Poly Haven, CC0
- Animaciones, espada y traje del protagonista (Modular Character Outfits - Fantasy) (`models/`): [Quaternius](https://quaternius.com), CC0; corteza de [Poly Haven](https://polyhaven.com), CC0
- Animales (`models/animals/`, preparados con `tools/animals.py`): ciervo, cierva, conejo, gallina, gallo, pez y mariposa de Čestmír Dammer para Kelgar, y [cuervo](https://opengameart.org/content/raven-0), en [OpenGameArt](https://opengameart.org), CC0
- Escenario (`props/`, `terrain/`): casas y objetos de Quaternius (Medieval Village y Fantasy Props MegaKit), CC0; texturas de paredes, tejados, madera, metal y telas (`tools/scans.py`), árboles y plantas (`tools/bake_trees.py`), rocas y cielo (`assets/sky.hdr`) de Poly Haven, CC0
- Voces de las gallinas (alys) y del cuervo (NPS/David Restivo, Yellowstone) (`sounds/`): Wikimedia Commons, dominio público
- Resto de sonidos (`sounds/`): grabaciones CC0 preparadas con `tools/sounds.py`, de [OpenGameArt](https://opengameart.org) (Park ambiences, Fire Crackling, Fireplace Sound loop, Fantozzi's Footsteps, Fantasy Weapons and Apparel SFX Library, Swishes Sound Pack, 37 hits/punches, 75 CC0 breaking / falling / hit sfx, Male Grunt/Yelling sounds, Monster snarls, 16 Monster Growls, Bear Growls, 80 CC0 creature SFX, Ghost Monster Voice, Blacksmith's Hammer, Hammer on Anvil, Bell dings/chimes) y [Kenney](https://kenney.nl) (RPG Audio)
- Letras (`fonts/`): Cinzel y Alegreya Sans, SIL Open Font License 1.1
- Resto de contenido propio: [CC BY 4.0](LICENSE-ASSETS)
