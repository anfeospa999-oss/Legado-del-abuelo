# El Legado del Abuelo: El Machete del Diablo — Demo Jugable (Etapas 1 y 2)

## Cómo abrir y ejecutar en Godot 4.7.2
1. Extrae este archivo ZIP en una carpeta nueva (sin sobrescribir tu proyecto anterior).
2. Abre **Godot 4.7.2** → **Importar** → selecciona `project.godot`.
3. Espera a que Godot importe automáticamente las hojas de sprites (`.png`) y audios (`.wav`).
4. Pulsa **F5** para iniciar desde el Menú Principal (`scenes/ui/MainMenu.tscn`), o abre `scenes/levels/Nivel01_FincaYQuebrada.tscn` y pulsa **F6** para entrar directo al primer nivel.

## Validación por CLI recomendada (AGENTS.md)
```bash
godot --headless --path . --editor --quit
```

## Controles por defecto (configurables en Opciones -> Controles)
- **A / D** o **Flechas**: Caminar
- **Shift**: Correr
- **Espacio / W**: Saltar (altura variable + coyote time)
- **W / S** (en escalera): Subir / bajar escalera de madera
- **S**: Agacharse
- **J / Z**: Machetazo rápido
- **K / X**: Machetazo fuerte (mayor daño y alcance)
- **E / F**: Interactuar (leer pistas, guardar en fogata, avanzar diálogos)
- **Esc**: Pausa
