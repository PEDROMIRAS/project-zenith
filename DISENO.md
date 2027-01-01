# Diseño de Project Zenith

Las secciones marcadas con *(propuesta)* están por confirmar. El resto está decidido.

## En una frase

Un guardián sin memoria recorre un mundo abierto para devolver la vida a los árboles de luz que un dios olvidado está marchitando.

## Pilares

- **Explorar y luchar.** Es lo que se hace la mayor parte del tiempo.
- **Aventura épica y madura.** Fantasía con luz, pero seria: colores apagados, luz de atardecer y criaturas inquietantes. Nada de aspecto infantil.
- **La luz se nota.** Recuperar un árbol cambia a la vista toda su región.

## Historia

- **Protagonista:** un viajero sin memoria. Fue guardián de los árboles, se enfrentó al dios olvidado y perdió. El dios le arrebató los recuerdos.
- **Antagonista:** un dios olvidado, villano clásico, que quiere devolver el mundo a la oscuridad en la que reinaba.
- **Conflicto:** los árboles de luz se apagan y la tierra a su alrededor se marchita.
- **Avance:** cada árbol recuperado devuelve un recuerdo y un poder.
- **Narración:** escenas dentro del juego, con los personajes moviéndose y actuando.
- **Final:** lo decide el jugador, con varios finales posibles.

### Las guardianas

Cada pueblo tiene una guardiana unida al árbol de luz de su región, inspirada en las guardianas de Dark Souls. Nacieron del árbol y son parte de él: si se marchita, ellas también. Alba es la primera; la segunda es Hedra.

- **Alba**, de la aldea: joven, dulce, no duerme.
- **Hedra**, de Raigal *(propuesta)*: más vieja, severa y orgullosa. Nunca se la ve comer. Recibe al protagonista con «Llegas tarde» y se le escapa un «otra vez». Su árbol no se marchitó en pie: lo hundió bajo las ruinas el propio protagonista, para esconderlo del dios olvidado (decidido). Ella lo sabe y no se lo ha perdonado.

Funciones (las dos primeras ya están en el juego; el resto es *propuesta*):

- En el pueblo, junto a ella, se descansa: se recupera la vida, se guarda la partida y vuelven los enemigos comunes.
- Al morir, se reaparece en el último lugar donde se descansó.
- Entrega el poder del árbol y orienta hacia el siguiente destino.
- Reconoce al protagonista, pero no se lo dice al principio.

## Mundo

Mundo abierto y continuo, con un orden recomendado, desvíos, secretos y atajos.

Orden y poderes *(propuesta)*:

| Región | Árbol y pueblo | Poder | Qué abre |
|---|---|---|---|
| Prado (inicio) | Alba | Destello: golpe de luz | Quema raíces oscuras que cortan el paso |
| Bosque profundo (la tierra y el pueblo, hechos) | Árbol hundido en una caverna bajo las ruinas (decidido), que guarda un antiguo guardián comido por las raíces. Raigal, de leñadores, con Hedra | Impulso: esquiva larga que atraviesa a los enemigos sin herirlos (decidido) | Cruza huecos |
| Costa y pantano | Por definir | Raíz: gancho de luz | Alcanza sitios elevados |
| Desierto con ruinas | Por definir | Escudo de luz | Atraviesa tormentas de arena |
| Montaña nevada | Por definir | Llama: luz permanente | Resiste el frío y la oscuridad |
| Dominio del dios | Ninguno | — | Final |

## La aldea de Alba

Cada pueblo debe sentirse habitado: oficios a la vista, rutinas y comentarios al pasar. Lo que dicen los vecinos cambia cuando el árbol se salva.

- **Comercio:** Tobar, el herrero; Nerea, la boticaria; Iria, la mercadera. La luz es la moneda.
- **Vecinos:** Bruna lleva la taberna, Elio el campo, Mateo pesca en el lago, Bren guarda el camino del norte, Lía caza, Uxía acarrea agua, Oto y Sabela beben en la puerta, Breixo y Dora dentro, y Aldara, la más vieja, recuerda al antiguo guardián.

- **Taberna El Rescoldo:** se puede entrar, comer y dormir.
- **Animales:** gallinas junto al campo, conejos, cuervos, peces en el lago y mariposas. Los ciervos solo quedan junto a la cascada; cuando sana el árbol vuelven al bosque del norte.
- **Casas:** un camino de tierra lleva a cada puerta, que se abre y se cierra, y se puede entrar en todas. Tienen el fuego encendido, y lo que hay dentro cuenta quién vive allí: Tobar, Nerea, Bren, Iria, Aldara, Lía y Elio.

## Objetos y sueños

- **Consumibles:** manzana, guiso, aceite para la espada y ámbar. Usarlos lleva un momento, pero no detiene: se puede andar y correr mientras tanto, y una tecla pulsada durante un golpe o una voltereta espera su turno. Un golpe recibido los interrumpe, así que no salvan de una pelea mal llevada.
- **Pesca:** en el lago y en la poza, con un juego de habilidad como el de Stardew Valley. Da un pez, cuyo uso está por decidir.
- **Recuerdos:** objetos que cuentan quién era el protagonista. Hay dos en el prado: medio sol de bronce, junto al lago, y una carta de su puño y letra, tras el árbol: «Empieza por Alba. No le digas que lo sabes».
- **Sueños:** cada noche en una cama devuelve un fragmento del pasado. Hay tres; cada región debería añadir los suyos.

## Zonas marchitas

Solo se marchita la tierra que rodea al árbol enfermo; el resto de la región conserva su color y su vida. La zona marchita es oscura y morada, con niebla y raíces negras. Al salvar el árbol, la luz se extiende desde él y la recupera.

El árbol está al final de cada región, y llegar hasta él es el objetivo.

Los enemigos son criaturas corrompidas por las raíces *(propuesta)*. La primera meta termina con la bestia del templo.

## Gráficos

- **Estilo:** 3D realista. Sustituye al pixel art de la primera idea.
- **Personajes:** cuerpos y caras humanas realistas, cada vecino con edad, complexión, piel, pelo y ropa propios (`tools/cast.py`); parpadean y están animados: andar, encadenar golpes, esquivar, beber, sentarse y trabajar.
- **Protagonista:** fuerte, de hombros anchos y brazos gruesos; traje azul de explorador con capucha, hombrera de metal, brazales y botas de cuero.
- **Conversaciones:** la cámara se acerca a la cara de quien habla, los labios siguen las palabras y cada vecino tiene su expresión (alegre, seria o triste); al sanar el árbol, todos sonríen.
- **Escenario:** plantas, rocas y suelos sacados de escaneos reales; casas de piedra y entramado de madera; luz cálida de tarde y niebla suave.
- **Cámara:** baja, sigue al jugador con suavidad y gira con el ratón. En momentos clave enfoca lo importante.
- **Pantalla:** la vida es una barra continua con su porcentaje, más larga cuanto mayor es la vida máxima. El frasco y los objetos que se usan tienen cada uno su tecla, siempre la misma, y su hueco se llena mientras se usan. El minimapa enseña el camino y a quién hay cerca, pero no los objetos escondidos.

## Combate

Ágil y con esquiva. Tres golpes encadenados, el último más fuerte; el impacto se nota con una pausa breve, chispas, sacudida de cámara y sonido. Los enemigos avisan antes de atacar. Los poderes de los árboles sirven tanto para luchar como para explorar.

Al morir se pierde la luz acumulada, que queda donde caíste. Puedes volver a recogerla.

## Alcance

El objetivo es superar las 10 horas. Es mucho contenido para un mundo abierto, así que se construye región a región, y cada una debe poder jugarse terminada antes de empezar la siguiente.

### Primera meta: el prado completo *(propuesta)*

1. ~~Cámara baja y árbol de luz al final de la región.~~ Hecho.
2. ~~Tierra marchita que recupera el color al salvar el árbol.~~ Hecho.
3. ~~Esquiva y animaciones del protagonista.~~ Hecho.
4. ~~Jefe del templo.~~ Hecho. Las criaturas ya están animadas. El segundo tipo de enemigo, el ciervo marchito, vive en el Bosque Profundo.
5. ~~Alba como guardiana: descanso, guardado y reaparición.~~ Hecho.
6. ~~Aldea viva: vecinos, rutinas y tiendas.~~ Hecho.
7. ~~Primer poder y primer recuerdo.~~ Hecho, con la salida hacia el Bosque Profundo.

## Por decidir

- Nombres del protagonista, del dios olvidado y del mundo.
- Las otras tres guardianas y sus pueblos.
- Cuántos finales hay y qué decide el jugador.
- Música. Los efectos y el ambiente ya están, con grabaciones reales.
- Versión web: el navegador obliga a gráficos más ligeros.
