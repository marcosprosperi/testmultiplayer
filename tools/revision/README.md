# Carreras Locas · Revisión de arte y jugabilidad

Godot 4.7.2 en Windows. Las pruebas se hicieron sobre el proyecto fuente. El ejecutable de la carpeta de compilación queda sin cambios.

## Qué cambia al jugar

- **Largada.** Cuando el indicador de avance se vuelve amarillo en los últimos 0,33 s del 1, pulsá avanzar y mantenelo hasta el verde. Da 25 % de velocidad adicional en el suelo durante los primeros 0,65 s. No se acumula con el rebufo.
- **Rebufo.** Dura 0,18 s después de perder la estela. Se corta al frenar o invertir el sentido. Los corredores que ya llegaron o están reapareciendo dejan de dar impulso.
- **Controles.** El menú permite cambiar las teclas para acortar y alargar la soga. El cartel usa las teclas configuradas. La soga conserva el disparo manual. En la torre, apuntá desde el hueco para alcanzar el techo superior.
- **Recuperación.** Al volver a aparecer se limpian el aturdimiento, el salto pendiente y los empujes. Se evita recoger objetos o monedas durante la desaparición. La ruleta se detiene al perder el objeto.
- **Portal.** Con banderas desactivadas o sin otra por delante, da turbo. Al teletransportarte corta la soga.
- **Multijugador.** Al volver a la sala, el anfitrión pide a los clientes que dejen de enviar posiciones antes de borrar a los jugadores. Espera como máximo 0,8 s. La versión de red es 6. Todos deben usar la misma versión y huella de niveles.

## Arte

El mismo corredor animado aparece en el menú, la sala, la carrera y el podio. Se conserva el tamaño de colisión y el sistema de colores. La ilustración de portada, las insignias, las franjas de pista y los carteles usan diseños originales. Las monedas tienen un rayo y las sierras un núcleo rojo. Las cajas cambian de color y la ruleta muestra cuánto falta. Los fondos, la música, los enemigos y la mayoría de los terrenos originales se mantienen.

[Portada](menu.png) · [Configuración](keys.png) · [Largada](grid.png) · [Carrera](race.png)

## Pruebas y alcance

Cada fila muestra una corrida con siete bots y un anfitrión quieto. Se usaron dos modos. Con simulación acelerada, el reloj de las trampas puede avanzar a otra velocidad que los fotogramas de física. Por eso se repitieron en tiempo real los cuatro niveles con resultados incompletos. Los tiempos son segundos de física del primero y del último en llegar. Las caídas se estiman por desplazamientos grandes, que pueden incluir portales. La habilidad de los bots y los objetos varían entre partidas. Las filas se tomaron durante la revisión, con los arreglos de las pistas problemáticas comprobados por separado.

| Pista | Modo | En meta | Primero–último |
|---|---|---|---|
| Pradera | Acelerado | 7/7 | 75–108,6 |
| Atardecer | Acelerado | 7/7 | 84,8–100,2 |
| Cielo | Real | 7/7 | 90–100,5 |
| Mazmorra | Acelerado | 7/7 | 72,5–91,9 |
| Noche | Real | 7/7 | 93,8–116,8 |
| Bosque | Acelerado | 7/7 | 114,6–144,4 |
| Nieve | Acelerado | 7/7 | 105,3–145 |
| Volcán | Acelerado | 7/7 | 103,4–173,4 |
| Castillo | Acelerado | 7/7 | 119,1–148 |
| Infierno | Real | 7/7 | 39,6–46 |
| Glaciar | Real | 7/7 | 37,4–43,5 |
| Selva | Acelerado | 7/7 | 106,5–156,3 |
| Cumbre | Acelerado | 7/7 | 106,7–157,8 |
| Fortaleza | Acelerado | 7/7 | 82–103,2 |
| Soga lunar | Acelerado | 7/7 | 23,3–25,5 |
| Fundición | Acelerado | 7/7 | 53,5–59,9 |
| Torre de los ecos | Acelerado | 7/7 | 50,9–57,6 |

**Problemas reproducidos.** En tiempo real, antes de los ajustes, en Glaciar llegaban 0/7 y en Infierno 1/7. Los bots esperaban el recorrido completo de las prensas y les faltaba alcance para detectar algunas plataformas. Tras corregir ambos puntos llegaron 7/7 y 6/7 respectivamente. En Infierno también se ajustó el aterrizaje antes de la segunda fila de pinchos y llegaron 7/7. Se mantuvo la geometría de los desafíos.

**Soga.** Las pulsaciones simuladas completaron los tres niveles con 33, 91 y 65 disparos y registraron 3, 8 y 7 banderas. Se comprobó que mantener salto no cambia el anclaje, que el largo responde a los controles, que se conserva el impulso y que se puede reaparecer.

**Red local.** Dos procesos en la misma PC completaron conexión, carrera, reaparición, clasificación, segunda ronda, vuelta a la sala y nuevo campeonato. La separación máxima observada entre posición recibida y mostrada fue de 14,7 px y el mayor paso fue de 5 px. Tras el cambio de sincronización no reapareció el error de nodo eliminado. Algunas ejecuciones todavía informaron recursos pendientes al cerrar Godot. Falta verificar el cierre con audio y redes de mayor latencia.

## Próximas pruebas de diseño

1. **Puntos por monedas.** Cada moneda suma un punto y reduce un 4 % la velocidad en tierra hasta un 30 %. Ocho monedas extra superan los siete puntos de diferencia entre primero y segundo. En pistas de soga se corre menos por tierra y la penalización pesa menos. Conviene comparar resultados con y sin monedas antes de cambiar el puntaje.
2. **Dificultad.** En las corridas aceleradas Volcán y Cumbre tuvieron 26 y 33 desplazamientos grandes. Repetir con personas y registrar en qué bandera reaparecen antes de mover trampas.
3. **Objetos.** Medir en partidas humanas cuántas posiciones recuperan portal, turbo y estrella por pista. Se conservaron los pesos de la ruleta para evitar cambiar el balance sin esos datos.
4. **Accesibilidad.** Probar texto largo, mandos y pantallas pequeñas. Faltan opciones para reducir destellos de rayo y movimiento de la interfaz.

## Repetición

Desde la raíz, usar el ejecutable local de Godot. Los índices empiezan en cero. Para medir trampas, mantener la velocidad normal y evitar el modo de fotogramas fijos. El último comando requiere salida gráfica y actualiza las cuatro capturas. Los guiones de prueba se ejecutan con preferencias aisladas.

~~~sh
godot --headless --max-fps 60 -s tools/tests/bots_race.gd -- 9
godot --headless -s tools/tests/rope_race.gd -- 14
godot --headless -s tools/tests/rope_race.gd -- 15
godot --headless -s tools/tests/rope_race.gd -- 16
godot --rendering-method gl_compatibility -s tools/tests/review_screen.gd
~~~
