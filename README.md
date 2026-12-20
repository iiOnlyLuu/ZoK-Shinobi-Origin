# ZoK · Shinobi Origins

Hub en Luau para Shinobi Origins.

- **Farm:** misiones y jefes en una sola categoria.
- **Farm Options:** habilidades, activacion de C/Z y nivel de cada forma.
- **Settings:** modos Illegal y Legit, distancia de combate y arma.
- **Others:** Auto Susanoo con los minijuegos de Tony Uch integrados.
- Configuracion por cuenta y Anti-AFK activo mientras el Hub esta abierto.

Illegal conserva el desplazamiento y combate del Hub anterior. Legit usa rutas a pie, controles normales, colisiones y restricciones nativas de las tecnicas; conserva la regeneracion de chakra en segundo plano. La cantidad real de chakra sigue dependiendo del servidor.

## Cargar

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/iiOnlyLuu/ZoK-Shinobi-Origin/main/ZoK_Shinobi_Origins.luau"))()
```

## Verificacion

Sintaxis comprobada con Luau 0.746. Pruebas locales de rutas, liberacion del teclado, controles C/Z y restricciones de combate aprobadas. En juego se comprobaron la interfaz, el calculo de rutas y el desplazamiento con W. Falta validar el controlador final de Legit recorriendo una mision o un jefe completo.

Auto Susanoo se probo hasta el desbloqueo confirmado por el servidor.

Combate Legit: usa movimiento equivalente a WASD, tandas de melee con pausas cortas, retroceso y movimiento lateral con comprobacion de paredes/suelo. Desde distancia lanza las habilidades seleccionadas y vuelve a acercarse. Seleccionar Legit activa Auto Skills; las habilidades siguen configurandose en Farm Options. El 90% corresponde a decisiones de apuntado al objetivo, con prediccion corta del movimiento; no es una garantia de impactos reales. No modifica proyectiles, hitboxes ni la vida del enemigo. Pruebas locales del ciclo y de 10.000 decisiones de apuntado aprobadas; prueba completa en Roblox pendiente.

Revision r03: el farm no gira la camara ni mueve el cursor. La navegacion usa el movimiento nativo del jugador en coordenadas del mapa y cede ante WASD, salto o acciones manuales. Las habilidades automaticas reciben su objetivo sin mover la vista; se conserva el apuntado nativo cuando interviene el usuario. Pruebas en vivo: Saara derrotada con r02 (16 lanzamientos), navegacion r03 sin cambios de camara/cursor y prioridad manual de W con reanudacion confirmadas. Las misiones de otra zona aun requieren validar su recorrido completo.
