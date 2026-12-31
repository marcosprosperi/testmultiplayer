# Herramientas de generación

Scripts de Python que generan contenido del juego. Godot no los procesa (`.gdignore`).

- `gen_levels.py` + `levelgen2.py`: generan todos los niveles (`scenes/level_1.tscn`, `level_2.tscn`…)
  a partir de "secciones" (corridas, pozos, escaleras, trepadas, caídas, aplastadores, enemigos, globos…).
  Cada nivel es una función en `gen_levels.py`; cambiá la lista de secciones y regenerá:

      cd tools && python3 gen_levels.py ../scenes        # todos
      cd tools && python3 gen_levels.py ../scenes 2 4    # solo el 2 y el 4

  Ojo: regenerar pisa los cambios hechos a mano en esos niveles desde el editor.
  Un nivel nuevo también hay que sumarlo a la lista `levels` de `scenes/main.tscn` (nombre y dificultad).
  Al generar se actualiza `race/levels_version.gd`, la "huella" de los niveles: es parte de la versión
  del juego, y dos versiones con niveles distintos no se dejan jugar juntas.
- `gen_nes.py`: todo el arte (`resources/nes/`, `race/backgrounds/*.tscn` y el ícono): los terrenos con la paleta
  de cada ambiente, la piedra, los personajes, enemigos, trampas, poderes y las capas de parallax
  (`python3 gen_nes.py ../resources`). Los dibujos están escritos con letras, una por color (`LETTERS`).
  `ui/nes.gd` es quien los estampa en el juego. Un ambiente nuevo: su paleta en `GROUNDS`, sus capas en `SCENES`,
  y su fuente de tiles en `level_tileset.tres` y en `GROUND` de `levelgen2.py`.
- `gen_sounds.py`: genera los efectos de sonido de `sounds/` (`python3 gen_sounds.py ../sounds`). Necesita numpy.
- `gen_music.py`: genera la música en loop de `sounds/` (`music_menu`, `music_race` y `music_dark`
  para la cueva y la noche) con melodías escritas como notas (`python3 gen_music.py ../sounds`).
  Necesita numpy.

## Pruebas

En `tests/` hay guiones que juegan solos, sin ventana. Sirven para ver que un cambio no rompió nada
(`godot` es el ejecutable de Godot 4):

- **Carreras de bots en todos los niveles** (unos 4 minutos): ¿llegan todos a la meta?, ¿cuánto tardan?,
  ¿dónde pierden? Un nivel donde los bots dejan de llegar suele tener un salto imposible o una trampa injusta.

      tools/tests/run_bots.sh godot          # todos los niveles a la vez
      tools/tests/run_bots.sh godot 3 10     # solo el 3 y el 10

  Imprime una línea `RESULT` por nivel; el detalle de cada carrera queda en `/tmp/bots_race/`.
  Lo normal: 7/7 en todos, con pocas caídas, salvo en los niveles "¡Extremo!" (muchas caídas, y puede que no lleguen todos).

- **Dos jugadores en red** (host e invitado en la misma PC): unirse, cómo se ve el otro, perder y volver,
  el límite de tiempo, la carrera siguiente, volver a la sala y correr otra vez. Cada uno imprime lo que ve
  y lo que debería ver ("expect…").

      godot --headless --path . -s tools/tests/two_players.gd -- host &
      godot --headless --path . -s tools/tests/two_players.gd -- client

- **La soga:** cómo se comporta (`physics`) y una carrera entera de cada nivel de soga con teclas (14, 15 y 16).

      godot --headless --path . -s tools/tests/rope_race.gd -- physics
      godot --headless --path . -s tools/tests/rope_race.gd -- 14

- **Los enemigos** contra un jugador de verdad: si lastiman, se aplastan o te hacen rebotar como deben.
  El número es el nivel (0, 11 o 13).

      godot --headless --path . -s tools/tests/enemies.gd -- 0

- **Los niveles a la vista:** que nada cuelgue del aire y que no haya una bandera pegada a la meta.

      python3 tools/tests/check_levels.py

- **Los niveles de globos:** con 7 bots de principio a fin (18 a 20, o sea índices 17 a 19), y las reglas una por una
  (solo y con dos jugadores en red).

      godot --headless --path . -s tools/tests/balloons.gd -- 17
      godot --headless --path . -s tools/tests/balloons_rules.gd -- alone
      godot --headless --path . -s tools/tests/balloons_rules.gd -- host &
      godot --headless --path . -s tools/tests/balloons_rules.gd -- client

  Los mapas están dibujados con letras en `arenas.py`. `run_bots.sh` es para las carreras (todos menos los de puntaje: 18 a 20 y 25).

- **Los niveles con reglas propias** (21 a 29, o sea índices 20 a 28): una carrera entera entre dos pantallas, y que las dos
  coincidan. Las reglas están en `race/block_well.gd`, `line_well.gd`, `ambush.gd`, `ice_tower.gd`, `fish_river.gd`, `deep_fall.gd`, `headers.gd` y
  `pump_up.gd`; el terreno y los números, en `stages.py`.

      godot --headless --path . -s tools/tests/stages.gd -- host 20 &
      godot --headless --path . -s tools/tests/stages.gd -- client 20

- **Líneas:** una partida entera con 7 bots: quién cae, quién llega y si los puestos salen bien.

      godot --headless --path . -s tools/tests/line_well.gd

- **Emboscada:** las teclas de una persona: pisar soldaditos, saltar tótems, los puentes, el río y la cascada.
- **Trapecios** (`circus.gd`): las teclas de una persona: agarrarse, soltarse, las camas elásticas, los leones y el Portal, y
  cuánto margen hay para soltarse de cada trapecio.

      godot --headless --path . -s tools/tests/ambush.gd

- **Steam:** `steam_addon.gd` dice si el complemento instalado tiene todo lo que usa el juego; `steam.gd` prueba las salas
  con un Steam simulado (dos juegos con la misma carpeta, uno `host` y otro `client`).

El juego acepta `-- --port=N` para usar otro puerto (así corren varias partidas a la vez en la misma PC).

## Cómo se diseña un nivel

Cada nivel tiene **una idea propia** (los carneros, los cocodrilos, los muñecos de nieve...), en cuatro pasos:

1. **Enseñar:** la idea aparece sola, donde equivocarse no cuesta casi nada.
2. **Desarrollar:** la misma idea, más seguida o más difícil.
3. **Dar vuelta:** mezclada con otra cosa, o sobre un pozo.
4. **Examen:** todo junto antes de la meta.

Entre tramos difíciles va uno tranquilo (monedas, bandera, cajas). `high_road` da dos caminos: abajo, con
enemigos; arriba, más rápido y con premio, pero con huecos.

| Enemigo | Qué te pregunta |
| --- | --- |
| Gallina (`hen`) | ¿Sabés pisar? |
| Erizo (`spiky`) | ¿Sabés qué no se pisa? |
| Carnero (`ram`) | Avisa, embiste y queda mareado: ¿cuándo pasás? |
| Topo (`mole`) | Bajo tierra no lastima: ¿dónde va a salir? |
| Araña (`spider`) | Baja y sube por su hilo: ¿pasás por abajo ahora? |
| Caracol (`snail`) | Es un resorte: ¿lo usás para ir por arriba? |
| Mono, muñeco de nieve, esqueleto, diablillo (`thrower`) | ¿Dónde va a caer lo que tira? |
| Gólem (`golem`) | Levanta los puños y golpea: ¿saltás la onda? |
| Cocodrilo (`hazards/croc`) | Es un escalón hasta que abre la boca |

Un enemigo nuevo hereda de `Enemy` y calcula su posición solo con el reloj de la carrera (`patrol_offset(t)`):
así no hace falta sincronizarlo y los bots pueden anticiparlo. Después se agrega en `enemy()` de `levelgen2.py`.
