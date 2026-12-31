# Carreras Locas

Juego de carreras de plataformas para hasta 8 jugadores en red, hecho con Godot 4.
Cada carrera es un nivel con trampas, enemigos, monedas y poderes; al final del
campeonato gana quien juntó más puntos. Los lugares libres se pueden completar con bots.

## Cómo se juega

| Acción | Teclado | Gamepad |
|---|---|---|
| Moverse | A / D o flechas | Cruceta o stick izquierdo |
| Saltar (un toque: salto corto; mantener: salto largo) | Espacio o flecha arriba | Botón de abajo (A / ✕) |
| Usar el poder | E | Botón de la izquierda (X / ☐) |
| Pausa | Esc | Start |
| Ver el campeonato | Tab (mantener) | |
| Pantalla completa | F11 | |

Las teclas se pueden cambiar en **Opciones → Controles**.

- **Monedas:** cada una suma 1 punto al final de la carrera, pero te hace correr un poco más lento (saltás igual de lejos).
- **Poderes:** se consiguen en las cajas "?". Cuanto más atrás vas, mejores salen.
- **Banderas:** si perdés, volvés a la última bandera que tocaste.
- **Límite de tiempo:** cuando llega la primera persona, el resto tiene 2 minutos
  para terminar. Quien no llega queda atrás, ordenado por cuánto avanzó.

### La soga

En Soga lunar, Fundición y Torre de los ecos no se salta: se usa una soga como la del Worms Armageddon.

- **Apuntar:** arriba / abajo mueven la mira; izquierda / derecha eligen el lado.
- **Disparar y soltar:** la tecla de saltar. La punta vuela y se pega a cualquier superficie; si no llega, no engancha.
- **Balancearse:** izquierda / derecha empujan. Arriba acorta la soga (y te acelera), abajo la alarga.
- La soga se dobla en las esquinas, rebotás contra las paredes y con velocidad podés pasar por arriba.
- Al soltar seguís con el impulso que traías, sin control en el aire: podés volver a disparar enseguida.

Desde el piso: dispará, mantené arriba para despegarte y recién ahí balanceate.

### Los niveles de globos

Laguna, Tormenta y Caldera no son carreras: son una sola pantalla, al estilo de Balloon Fight, y a los 75 segundos
gana quien juntó más globos (si empatan, quien llegó primero a esa cantidad).

- **Volar:** cada toque de la tecla de saltar es un aleteo; mantenerla aletea sola. Izquierda / derecha empujan.
  Si salís por un costado, volvés por el otro.
- **Puntos:** globo rojo 1, dorado 3, gallina 2 (solo cayéndole encima), globo de un rival 1 (cayéndole encima).
  Cada globo suma además 1 punto al campeonato, como las monedas.
- **Tenés dos globos.** Si te pinchan los dos, quedás afuera un momento. Quieto en el piso te inflás uno nuevo.
- **Cuidado con** el agua o la lava, los peces (avisan con burbujas), las chispas (la nube titila antes) y las bolas de fuego.

### Los niveles con reglas propias

- **Bloques:** caen piezas, cada vez más seguido, y se apilan. Esquivalas (el cuadro que titila avisa dónde caen), trepá la pila y salí por arriba.
  Si te aplastan volvés en la parte baja de la pila. Tampoco podés quedarte escondido debajo: a los 5 segundos perdés.
- **Líneas:** otro pozo, pero las líneas completas se limpian y toda la pila baja (y vos con ella). Las piezas caen de a una
  y arman una escalera hasta el borde: trepala. Acá, si te aplastan, quedás afuera: el primero en caer termina último, el
  segundo anteúltimo, y así. Los que llegan quedan adelante, en el orden en que llegan.
- **Emboscada:** cruzá la selva pisando soldaditos de lata y saltando tótems que escupen semillas. Los puentes revientan
  detrás del primero que pasa; en el río se camina, pero lento. Después se trepa la cascada, entre rocas que caen.
- **Trapecios:** cruzá la carpa del circo colgado. Los trapecios se balancean solos y te agarrás al tocarlos; con saltar te
  soltás. Hay camas elásticas que te salvan, aros de fuego y leones abajo.
- **Témpano:** rompé el hielo saltando con la cabeza y subí por el agujero. La piedra no se rompe, y el hielo se vuelve a cerrar.
- **Contramano:** cruzá los ríos saltando sobre los peces, que nadan para el otro lado. Los violetas se sumergen (avisan con
  burbujas) y los que tienen púas no se pisan.
- **Precipicio:** caen todos juntos. Cada trampa que tocás te manda para arriba: el que menos choca llega primero.
  Abajo caés más rápido, arriba frenás.
- **Jueguitos:** 60 segundos sin que se te caiga la pelota (la de tu color). Todos corren por todos lados, y las pelotas rebotan en las cabezas y las pelotas de los demás. Cada cabezazo suma 1; saltando la mandás contra las piedras y suma otro.
  Si se cae, la próxima tarda un poco en venir. Pegale con el medio de la cabeza: de costado sale baja y para afuera. Hay
  ráfagas de viento (se ven venir) y piedras que se sueltan de arriba y te marean (tiemblan antes); todo se acelera con el tiempo.
- **A inflar:** arriba y abajo, una y otra, lo más rápido que puedas. Si parás, se desinfla. Gana el primer globo lleno.

### Entre carreras

La carrera siguiente arranca cuando todas las personas tocan **¡Listo!** (los bots no hace falta que acepten). Si alguien
no contesta en 15 segundos, el host puede arrancar sin esperar.

## Jugar con otros

### Por Steam

Hace falta el complemento **GodotSteam GDExtension 4.4+** (en Godot: AssetLib, buscar "GodotSteam", instalar, y reiniciar
el editor) y Steam abierto. Con eso aparece **Crear en Steam** en el menú: desde la sala invitás a tus amigos conectados, o
ellos encuentran la partida en "Unirse a una partida". Sin el complemento o con Steam cerrado, el juego funciona como siempre.

Usa el número de prueba de Valve (480, "Spacewar"); el propio va en `APP_ID`, en `autoload/SteamNet.gd`. El `.exe` exportado
va acompañado de archivos `.dll`: hay que mandarlos juntos.


Quien arma la partida toca **Crear partida** y elige las reglas y los niveles en la sala.

- **En la misma red (misma casa):** los demás tocan **Unirse a una partida** y la partida aparece sola en la lista.
- **Por internet:** los demás escriben la IP del host en "O escribí la IP del host". Dos formas de que esa IP funcione:
  - *Red privada virtual (lo más simple):* todos instalan [Tailscale](https://tailscale.com) (o ZeroTier / Radmin VPN),
    entran a la misma red y usan la IP que muestra el programa (en Tailscale empieza con `100.`).
  - *Abrir el puerto:* el host toca **Abrir a internet** en la sala: el juego le pide al router que abra el
    puerto (UPnP) y muestra la IP pública para pasarles. Se cierra al salir de la partida. Si el router no lo
    permite, se puede redirigir a mano el puerto **8080 UDP** a la PC del host.
    No funciona si el proveedor de internet comparte la IP entre clientes (CGNAT): el juego avisa.

Todos tienen que tener **la misma versión** del juego (se ve arriba a la derecha en el menú,
por ejemplo `v3.2f79362e`). Si no coincide, el juego avisa y no deja entrar.

## Exportar para Windows

1. En Godot: **Proyecto → Exportar → Manage Export Templates → Download and Install** (una sola vez).
2. Elegir "Windows Desktop" → **Export Project...**, destildar "Export With Debug" → **Save**.
3. Queda `build/CarrerasLocas.exe` (un solo archivo). Esa carpeta no se sube al repo.

## Publicar una versión (release)

GitHub arma el juego para Windows y lo publica solo. Dos formas de pedirlo:

- En GitHub: **Actions → Release → Run workflow**, escribir el nombre de la versión (por ejemplo `v4`).
- O subir una etiqueta: `git tag v4 && git push origin v4`.

En unos minutos aparece en **Releases** un zip con `CarrerasLocas.exe` para pasarle a quien quieras.
Para probar el mismo armado en tu PC (Linux): `tools/ci/build_windows.sh`.

## Cómo está armado

| Carpeta | Qué hay |
|---|---|
| `autoload/` | Lo que vive toda la partida: red (`NetworkManager`), jugadores y reglas (`PlayersManager`), la carrera (`RaceManager`), opciones, sonido, música |
| `scenes/` | Menú, escena principal, jugador y los niveles (`level_1.tscn` … generados, ver abajo) |
| `race/` | Lo que hay en un nivel: enemigos, trampas, poderes, fondos, banderas, meta, y el cerebro de los bots |
| `lobby/`, `hud/`, `ui/` | Sala de espera, lo que se ve durante la carrera, menús y tema visual |
| `tools/` | Generadores de niveles, fondos, sonidos y música (Python), y las pruebas. Ver [tools/README.md](tools/README.md) |

Los enemigos y las trampas se mueven con el reloj de la carrera, así están en el mismo
lugar en todas las pantallas sin mandar nada por la red. Cada jugador mueve a su propio
personaje y decide cuándo pierde; el host decide lo que es de todos (monedas, poderes, llegadas).

Si cambiás algo que haga que dos versiones no puedan jugar juntas (reglas, poderes, mensajes de red),
subí `GAME_VERSION` en `autoload/NetworkManager.gd`. Los cambios en los niveles se detectan solos.

## Info en pantalla

En la pausa (Esc), durante una carrera, elegís cómo se muestran el puesto, los puntos, las monedas y el recorrido: Clásica,
Franja abajo, Arcade, Mínima o Tabla en vivo. Cambia en el momento y queda guardado. Están en `hud/race_info.gd`.
