# project-zenith

RPG de acción con personajes 2D en un mundo 3D, hecho con Godot 4.8.

**Estado:** prototipo inicial. De momento, hay una primera zona (pueblo, lago, bosque y templo en ruinas) con enemigos y una misión.

## Cómo jugar

1. Instala [Godot 4.8](https://godotengine.org/download).
2. Importa `project.godot` desde Godot y pulsa F5.

Muévete con WASD o las flechas, ataca con J o el clic izquierdo y rueda con Espacio o Mayús: mientras ruedas no te pueden herir. Mueve el ratón para girar la cámara (también con Q y R); Esc libera el puntero y un clic lo vuelve a capturar. Habla con Alba pulsando E para empezar la misión. Los enemigos brillan en amarillo justo antes de golpear: aléjate o golpéalos para interrumpirlos. Si te quedas sin vida, la partida se reinicia.

En el templo duerme la bestia. A ella no se la interrumpe a golpes. Tiene tres ataques: un zarpazo, una embestida si te alejas y un golpe al suelo cuya onda se cruza rodando. Con media vida se enfurece: es más rápida y golpea el suelo dos veces. Si huyes, vuelve a dormirse y se cura.

El diseño completo del juego está en [DISENO.md](DISENO.md).

## Próximos pasos

- [x] Combate en tiempo real contra un tipo de enemigo
- [x] Un NPC con diálogo y una misión
- [x] Una primera zona con terreno propio
- [x] Árbol de luz y tierra marchita que recupera el color
- [x] Animaciones y esquiva del protagonista, cámara giratoria
- [x] Jefe del templo con animaciones y barra de vida
- [ ] Guardado de partida

## Prueba

```sh
godot --headless --import
godot --headless --script tests/test_player.gd
godot --headless --script tests/test_quest.gd
godot --headless --script tests/test_movement.gd
godot --headless --fixed-fps 60 --script tests/test_world.gd
godot --headless --fixed-fps 60 --script tests/test_boss.gd
```

## Licencias

- Código: [MIT](LICENSE)
- Contenido de `assets/`: [CC BY 4.0](LICENSE-ASSETS)
