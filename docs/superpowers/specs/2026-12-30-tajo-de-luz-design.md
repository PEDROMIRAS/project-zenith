# El tajo de luz

Primer poder de los árboles. Diseño del 30 de diciembre de 2026, **aprobado** ese mismo día. Lo marcado con *(propuesta)* no lo ha pedido quien dirige el juego: se puede cambiar.

## Para qué

Salvar el árbol hoy no da nada. El diseño del juego promete un recuerdo y un poder por árbol, y que cada poder sirva para luchar y para explorar. Este es el primero de cinco y marca el tono de los demás.

**Decidido por quien dirige el juego:** que haga daño, que sea un tajo de luz a distancia y que se cargue peleando.

## Qué hace

- Sale un filo de luz desde la espada, corre a ras de suelo e ilumina lo que tiene cerca al pasar.
- Recorre 15 m, atraviesa a todos los enemigos y hiere a cada uno una vez.
- Quita el daño de la espada más 2: 3 al principio, lo justo para matar a una criatura de una vez, y 5 con la espada al máximo.
- Se detiene en paredes, rocas y troncos. Pasa por encima de hierba y arbustos y no afecta a los vecinos.

## Cómo se usa

1. Mantener el **botón derecho** *(propuesta; también la tecla K, porque atacar tiene la J)*. La espada se enciende y el protagonista mira hacia donde apunta la cámara. Puede andar despacio.
2. A los 0,6 s está listo. Al soltar, sale. Si se suelta antes, no sale y no se gasta.
3. Un golpe recibido, rodar o saltar lo cancelan, sin gastarlo.

## Cómo se carga

- Cada **tres golpes de espada acertados** dan un tajo. Se guardan **dos** como mucho.
- Los golpes del propio tajo no cuentan.
- Descansar, dormir o reaparecer los rellena.
- En pantalla: dos marcas de luz junto a la barra de vida, y la siguiente se va llenando por tercios. No se ven hasta tener el poder.

## Cómo se consigue

1. Con la bestia vencida y el árbol florecido, junto al tronco aparece «Tocar el árbol».
2. Recuerdo de unos 10 segundos: el valle se vuelve dorado y el protagonista se ve a sí mismo, de guardián, alzando esa misma espada ante el árbol. Dos frases como mucho *(propuesta)*.
3. La hoja se enciende y la pantalla enseña el botón.

Quien ya tenga el árbol salvado en su partida solo tiene que volver y tocarlo.

## Dónde se usa

- **La salida.** Detrás del templo hay hoy una pared de roca. Se abre un desfiladero al norte, cerrado por raíces negras más gruesas que no mueren con la luz del árbol. La espada rebota; el tajo las corta. Es la primera vez que hace falta.
- **Al otro lado** *(propuesta)*: unos 25 m de desfiladero que acaban en una niebla espesa, con el nombre «Bosque profundo». La segunda región es otro proyecto.
- **Grupos.** Las siete criaturas de ahora están solas y muy separadas. Con el árbol salvado, aparecen además dos grupos de tres en el bosque.

## Cómo debe verse

Realista y seco: una hoja de luz fina y su resplandor en el suelo y los troncos. **Muy pocas partículas**, unas chispas donde corta. Sin colores vivos ni estelas largas.

## Lo que no entra

- La segunda región y los otros poderes.
- Mejoras del tajo en las tiendas.
- Un segundo tipo de enemigo.
- Usarlo contra la bestia del templo: se consigue después de vencerla.

## Formas de hacerlo

| Forma | A favor | En contra |
|---|---|---|
| **Un filo que avanza (elegida)** | Se ve llegar, se puede esquivar si un día lo usa un enemigo, y ya hay una pieza parecida: la onda del jefe | Hay que seguir el relieve del suelo |
| Un rayo instantáneo | Lo más sencillo | No se ve viajar, y parece un disparo |
| Alargar el golpe de espada | Casi no hay que tocar nada | A 15 m no se entiende qué te ha dado |

## Piezas

- **El filo:** escena y programa propios, como `shockwave.gd`.
- **Protagonista** (`player.gd`): cargar, apuntar, soltar y contar golpes.
- **Partida** (`game.gd`): si se tiene el poder. Las partidas viejas siguen valiendo.
- **Pantalla** (`ui.gd`): marcas, aviso y lista de controles. También el `README.md`.
- **Árbol** (`light_tree.gd`): tocarlo y el recuerdo.
- **Valle** (`tools/world.gd`, `tools/props.gd`): desfiladero, raíces gruesas y grupos.

Orden: primero el tajo y su carga, que ya se puede probar; después el árbol y el recuerdo; al final, el desfiladero y los grupos.

## Cómo se comprueba

- **Tajo:** hiere a dos enemigos en fila una sola vez a cada uno, se para en una pared y no sale sin carga.
- **Carga:** tres golpes dan uno, nunca hay más de dos y descansar los rellena.
- **Partida:** el poder se guarda, y una partida anterior se abre sin fallos.
- **Valle:** las raíces cierran el paso hasta cortarlas, y nadie sale del valle, tampoco saltando.
- **Fluidez** en el bosque con un grupo de tres delante: por debajo de 16,6 ms, como hasta ahora.
- **Aspecto:** capturas y prueba de quien dirige el juego.
