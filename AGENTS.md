# AGENTS.md — El Legado del Abuelo: El Machete del Diablo

## Base técnica
- **Motor:** Godot 4.7.2
- **Lenguaje:** GDScript
- **Plataforma inicial:** Windows / PC
- **Género:** Aventura híbrida de acción y exploración 2D lateral
- **Referencia visual y jugable obligatoria:** Video de referencia adjunto por el usuario.

## Reglas innegociables
1. Trabajar únicamente en este proyecto nuevo; **NO** modificar ni borrar proyectos anteriores.
2. Mantener perspectiva **ESTRICTAMENTE 2D lateral tradicional** (personajes de perfil, desplazamiento horizontal, cámara lateral y parallax por capas). **NO** usar vista isométrica, cenital, 2.5D ni modelos 3D (aunque el GDD v0.1 mencionaba 2.5D, rige esta regla vigente).
3. **NO** inventar hechos de la historia, rasgos folclóricos ni recursos existentes.
4. Distinguir siempre entre contenido confirmado, propuestas del GDD y adaptaciones creativas propias del videojuego.
5. **NO** crear sistemas, carpetas, abstracciones, mecánicas RPG innecesarias ni documentos extensos en lugar de desarrollar.
6. **NO** afirmar que una función o corrección está probada sin ejecutar el juego en Godot 4.7.2 y comprobarla visual y funcionalmente.
7. **NO** reemplazar arte por figuras geométricas, maniquíes ni sprites provisionales como resultado final. **NO** fingir animaciones con escalado o deformaciones arbitrarias.
8. **NO** ejecutar `git reset`, `git clean`, borrados masivos ni operaciones destructivas.
9. **NO** hacer commits ni pushes sin autorización explícita.
10. Priorizar una demo corta, completa y muy pulida antes de expandir a los cinco capítulos.

## Flujo de trabajo y validación por CLI
- Trabajar en tareas pequeñas y verificables.
- Ejecutar `godot --headless --path . --editor --quit` para forzar la importación inicial de assets y detectar errores de carga/scripts.
- Si están disponibles en el entorno, ejecutar `gdlint` y `gdformat --check`.
- La validación por CLI **NO** sustituye ejecutar el juego y revisar visualmente: escala del personaje, pies alineados al suelo, animaciones, colisiones, cámara, combate, comportamiento de Moro, interfaz y guardado.
