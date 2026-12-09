# El Legado del Abuelo: El Machete del Diablo

Aventura híbrida de acción y exploración 2D lateral inspirada en la Colombia rural y su folclore.

## Ficha técnica
- **Motor:** Godot 4.7.2 (GL Compatibility)
- **Lenguaje:** GDScript
- **Plataforma inicial:** Windows / PC
- **Resolución base:** 640×360 escalado a 1280×720 (ventana / pantalla completa)
- **Perspectiva:** 2D lateral tradicional (personajes de perfil, desplazamiento horizontal y parallax por capas).

## Estructura del proyecto
- `project.godot`: Configuración principal, autoloads (`GameState`, `AudioManager`) y capas físicas (`Mundo`, `Jugador`, `Enemigos`, `Companero`, `Interactuables`).
- `scenes/`: Escenas de personajes (`Tomas.tscn`, `Moro.tscn`), enemigos (`JabaliSombrio.tscn`, `AnimaQuebrada.tscn`, `LaLloronaBoss.tscn`), interactuables, UI (`MainMenu.tscn`, `HUD.tscn`, `PauseMenu.tscn`, `OptionsMenu.tscn`, `DialogueOverlay.tscn`) y nivel (`Nivel01_FincaYQuebrada.tscn`).
- `scripts/`: Scripts GDScript organizados por dominio (`autoload`, `characters`, `enemies`, `interactables`, `levels`, `ui`, `utils`).
- `assets/`: Sprites PNG, capas de fondo parallax, props de entorno, gráficos de UI y audios WAV.
- `docs/`: Documentación de contexto y dirección visual/sonora.

## Ejecución y validación
1. Importación headless por CLI:
   ```bash
   godot --headless --path . --editor --quit
   ```
2. Verificación de estilo (si están instalados):
   ```bash
   gdlint scripts/
   gdformat --check scripts/
   ```
3. Ejecución del juego: abrir `project.godot` en Godot 4.7.2 y pulsar **F5** (`MainMenu.tscn`) o **F6** sobre `scenes/levels/Nivel01_FincaYQuebrada.tscn`. Consultar también [README_EJECUCION.md](README_EJECUCION.md).
