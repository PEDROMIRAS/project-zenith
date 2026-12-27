# project-zenith

RPG de acción con personajes 2D en un mundo 3D, hecho con Godot 4.8.

**Estado:** prototipo inicial. De momento, hay un escenario de prueba con un enemigo.

## Cómo jugar

1. Instala [Godot 4.8](https://godotengine.org/download).
2. Importa `project.godot` desde Godot y pulsa F5.

Muévete con WASD o las flechas y ataca con J o el clic izquierdo. El enemigo se pone amarillo justo antes de golpear: aléjate o golpéalo para interrumpirlo. Si te quedas sin vida, la partida se reinicia.

## Próximos pasos

- [x] Combate en tiempo real contra un tipo de enemigo
- [ ] Un NPC con diálogo y una misión
- [ ] Guardado de partida

## Prueba

```sh
godot --headless --import
godot --headless --script tests/test_player.gd
```

## Licencias

- Código: [MIT](LICENSE)
- Contenido de `assets/`: [CC BY 4.0](LICENSE-ASSETS)
