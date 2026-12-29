# Godlings: guía para trabajar en el código

God game en **Godot 4.7** (GL Compatibility), todo en GDScript (~21.700 líneas, sin los tests). Las
mecánicas están en `README.md`; la revisión de estructura y el plan de refactor, en `docs/PLAN.md`.

## Reglas

- **No edites a mano `world/world.tscn`, `actors/villager/villager.tscn` ni `project.godot`.** El
  editor de Godot suele estar abierto en la compu del usuario y los vuelve a guardar con lo que
  tenía, así que el cambio se pierde. Lo que haga falta se arma por código (por eso `WaterArea` se
  agranda en código y la versión está en `World.VERSION`). Si algo tiene que ir sí o sí ahí
  (autoload, InputMap, buses de audio), pedile al usuario que lo haga desde el editor.
- En la nube **no hay Godot**: no se puede correr el juego. Antes de commitear corré lo que no lo
  necesita: `pip install "gdtoolkit==4.5.0"`, `gdlint $(git ls-files '*.gd')` (la config está en
  `gdlintrc`; detecta errores de sintaxis) y `python3 tools/check_i18n.py`. gdlint no ve todo: una
  variable declarada dos veces o un miembro que ya no existe pasan. Eso lo encuentra la CI, que sí
  corre Godot (ver Tests y CI): después de pushear, fijate que pase. Lo que la CI no ve (cómo se
  juega) lo prueba el usuario en el juego: decile qué probar.
- Comentarios, textos del juego y docs en **español rioplatense** (voseo); commits en **inglés**
  (título corto y un cuerpo que cuenta qué cambia para el jugador).
- Si cambia una mecánica, un precio o una tecla, actualizá el README (su sección; la tabla de
  teclas de Controles la arma `python3 tools/controls_doc.py`).
- La versión va en tres lugares: `World.VERSION`, `project.godot` y `export_presets.cfg`.
- Commiteá los `.uid` (y los `.import`) junto con su archivo.

## Mapa

| Dónde | Qué |
|---|---|
| `world/world.gd` (`World`) | La raíz: capas (`Ground`, y `Props` con y-sort), crea los poderes y los conecta con el HUD, población y capacidad, rezos → ofrendas, brotes de gripe, zoom y paneo, menú de inicio y bajada de la cámara, **guardado y carga** (`save_game`, `_load_game`). |
| `actors/villager/villager.gd` (`Villager`) | El aldeano: el cuerpo y su física (arrastre, caída, agua, ahogo, empujones; en qué estado está lo dice `body()`, ver `enum Body`), el paseo, cómo es y su carnet, el escudo, la vacuna y la resurrección, los globitos (`say`) y el duelo. Cada sistema está en su componente (ver Archivos grandes). |
| `actors/villager/villager_age.gd` (`VillagerAge`) | Un componente del aldeano: la edad (crece, le salen canas, envejece, se muere de viejo) y si puede tener un bebé. |
| `actors/villager/villager_burn.gd` (`VillagerBurn`) | Un componente del aldeano: el fuego y el rayo (se prende o lo electrocuta, queda carbonizado y se hace cenizas). |
| `actors/villager/villager_freeze.gd` (`VillagerFreeze`) | Un componente del aldeano: el hielo (queda en un bloque de hielo, quieto, y se derrite solo; si cae de alto o se muere, se hace pedazos). No se guarda, como el fuego. |
| `actors/villager/villager_chat.gd` (`VillagerChat`) | Un componente del aldeano: las charlas (con quién, ir hasta el otro, hablar por turnos, cómo les fue, las peleas). |
| `actors/villager/villager_faith.gd` (`VillagerFaith`) | Un componente del aldeano: la fe y el miedo (devoto, fanático, hereje o aterrado), los rezos y las ofrendas, y cómo reacciona a tu mano. |
| `actors/villager/villager_prayer.gd` (`VillagerPrayer`) | Un componente del aldeano: las plegarias (cada tanto te pide comida, una cura, que cures a alguien que quiere, que castigues a un enemigo o una casa; si se lo cumplís a tiempo te cree más y deja ofrendas, y si no, te cree menos). El dibujito de arriba de la cabeza es `ui/prayer_mark.gd` (`PrayerMark`), que pone `NameTag`. |
| `actors/villager/villager_flu.gd` (`VillagerFlu`) | Un componente del aldeano: la gripe (la incuba, se enferma, estornuda y contagia, y se cura o se muere). |
| `actors/villager/villager_home.gd` (`VillagerHome`) | Un componente del aldeano: la casa (en qué choza vive, ir a dormir o a descansar, entrar y salir). |
| `actors/villager/villager_hunger.gd` (`VillagerHunger`) | Un componente del aldeano: el hambre y la comida (busca qué comer, va, mastica, se muere de hambre). |
| `actors/villager/villager_mood.gd` (`VillagerMood`) | Un componente del aldeano: el ánimo (lo que le toca por cómo está su vida, lo que le pasa, por qué está así) y los pesos `MOOD_*`. |
| `actors/villager/villager_sleep.gd` (`VillagerSleep`) | Un componente del aldeano: el sueño (el cansancio, dormir de noche y la siesta, acostarse y despertarse). |
| `actors/villager/villager_spore.gd` (`VillagerSpore`) | Un componente del aldeano: la espora zombi (contagio, hongos, el zombi que persigue y muerde, el brote) y el miedo de los sanos a los zombis. |
| `actors/villager/villager_stats.gd` (`VillagerStats`) | Un componente del aldeano: las estadísticas (por ahora el carisma: cae mejor charlando y contagia su fe). Una estadística nueva va acá. |
| `actors/villager/tribe.gd` (`Tribe`) | Estático: el líder de la tribu (el más aceptado, por carisma y afinidad; `elect` lo llama `World`), y cuánto lo sigue cada uno en la fe (`follow`). |
| `actors/villager/villager_sounds.gd`, `blood_pool.gd`, `zap_arcs.gd`, `ash_pile.gd`, `flames.gd`, `fight_cloud.gd` | Los sonidos sintetizados del aldeano y sus efectos (el charco de sangre, los chispazos del rayo, las cenizas, las llamas, la polvareda de las peleas). |
| `actors/villager/villager_idle.gd` (`VillagerIdle`) | Un componente del aldeano: los ratos libres (quieto, se sienta, se estira, bosteza, se rasca la cabeza, mira el horizonte, saluda a un amigo o baila, según cómo anda) y las reacciones a lo que hacés (festeja tus milagros, se tira al piso si cae un rayo cerca: `react`, `celebrate`, `duck_from`). No se guarda. |
| `actors/villager/villager_fish.gd` (`VillagerFish`) | Un componente del aldeano: pescar (con hambre va a una punta de la isla con una lanza, tira lanzazos y a veces saca un pez, que tira en la arena y se come; ver `world/fish.gd`, `Fish`). Mientras pesca es un rato libre más (`VillagerIdle.Act.FISH`). La lanza es `Spear` (`spear.gd`) y la pone `RigIdle.spear`. No se guarda. |
| `actors/villager/villager_grief.gd` (`VillagerGrief`) | Un componente del aldeano: el duelo (va a llorar a la tumba de los que quería, se arrodilla y le deja una flor; ver `world/grave.gd`, `Grave`). Arrodillado es un rato libre más (`VillagerIdle.Act.MOURN`). Quiénes lo van a llorar lo arma `Villager._mourn` y la tumba la deja `Villager._exit_tree`. No se guarda (lo que falta llorar lo guarda la tumba). |
| `actors/villager/villager_play.gd` (`VillagerPlay`) | Un componente del aldeano: los juegos de los chicos (la mancha, con una `Round` que comparten los que juegan; hacer un castillo de arena, ver `world/sand_castle.gd`, `SandCastle`; chapotear; y seguir e imitar a sus padres). Correr, hacer el castillo y chapotear son ratos libres (`VillagerIdle.Act`). No se guarda. |
| `actors/villager/villager_camp.gd` (`VillagerCamp`) | Un componente del aldeano: la fogata (al caer la noche va, se sienta en la ronda y después se va a dormir). Sentado es un rato libre (`VillagerIdle.Act.SIT`); lo que pasa en la ronda lo lleva `Campfire`. No se guarda. |
| `actors/villager/villager_farm.gd` (`VillagerFarm`) | Un componente del aldeano: trabajar en la huerta (sembrar, ir a la orilla a llenar la calabaza y regar, cosechar; una tarea por vez, planta por planta). Trabajando es un rato libre (`VillagerIdle.Act.BUILD`, `WATER` y `PICK`). La calabaza es `Gourd` (`gourd.gd`) y la pone `RigIdle.gourd`. Qué hay para hacer lo dice `Garden`. No se guarda. |
| `actors/villager/villager_build.gd` (`VillagerBuild`) | Un componente del aldeano: construir las chozas nuevas entre varios (va con un palo y la levanta a martillazos). Martillando es un rato libre (`VillagerIdle.Act.HAMMER`). La maza y el palo son `Mallet` (`mallet.gd`) y los pone `RigIdle.mallet`. Cuánto falta y dónde se para cada uno lo dice `Hut`. No se guarda (se guarda la obra). |
| `actors/villager/villager_statue.gd` (`VillagerStatue`) | Un componente del aldeano: ir a la estatua del dios (el que cree le reza y la limpia, el hereje la escupe: `VillagerIdle.Act.SPIT`). Lo que sube la fe por andar cerca es `Statue.aura`. No se guarda. |
| `actors/villager/villager_canoe.gd` (`VillagerCanoe`) | Un componente del aldeano: salir a pescar en la canoa (hasta la punta del muelle, remar, pescar, escaparse del tiburón y volver con los peces). Arriba de la canoa (`Villager.boat`, `Body.ABOARD`) `is_idle()` da false y lo mueve ella; el que se cae pasa por `Villager.overboard()`. Remar es `VillagerIdle.Act.ROW`; el remo es `Paddle` (`paddle.gd`) y lo pone `RigIdle.paddle`. No se guarda. |
| `actors/crab.gd` (`Crab`) | Los cangrejos de la orilla: caminan por el borde de la isla, escapan y se entierran; los chicos los persiguen (ver `VillagerPlay`). Los mantiene `Crab.Colony`, que crea `World`; no se compran ni se guardan. |
| `actors/villager/villager_rig.gd` | El esqueleto 2D y lo que se dibuja encima (cara, pelo, ojos). Los hongos son `RigFungus` (`rig_fungus.gd`) y el esqueleto de los rayos X, `RigXRay` (`rig_xray.gd`). |
| `actors/villager/rig_idle.gd` (`RigIdle`) | Cómo se ven los ratos libres en el esqueleto: poses armadas con claves en el tiempo (`_k`), mezcladas con la de caminar, y qué se dibuja encima de qué (la mano delante de la cara, las manos detrás de la espalda). Para ver cómo queda una pose sin abrir el juego, `tools/idle_frames.gd` saca una tira de cuadros de cerca. |
| `actors/villager/relations.gd`, `genealogy.gd`, `names.gd` | Estáticos: afinidad y vínculos por número de carnet, con el historial; los que ya no están, para el árbol; nombres al azar. |
| `actors/shark.gd` | El tiburón (en `World` se duplica hasta `Shark.MAX`). |
| `actors/kraken.gd` (`Kraken`) | El kraken: a quién agarra (los que flotan, la canoa, los de la orilla), los tentáculos y lastimarlo (`hurt_near`). Lo crea `World` (`kraken`); si está comprado y prendido lo dice `Game.kraken_owned` / `kraken_on`. Al que tiene lo mueve él (`Villager.carrier`). |
| `weapons/` | Un nodo por poder, todos hijos de `Power` (`power.gd`: lo común, y `Power.all()` / `aiming()`): `Gun`, `Lightning`, `Fireball` (fuego), `Frost` (hielo), `Meteor`, `Tornado`, `Storm` (diluvio, no se apunta), `Quake` (terremoto, tampoco se apunta), `Wave` (la ola gigante, ídem: lleva a los que agarra con `Villager.carrier`), `Gust` (la ráfaga: empuja, y `Hut.unroof`), `Plague`, `Spore`, `Cure`, `Feed`, `FoodRain` (la lluvia de comida, no se apunta). `Charm` (Cupido, Discordia, Amistad) y `Miracle` (Resurrección, Escudo, Vacuna) van por `Kind`. `World._create_powers` los crea en el orden de la barra. |
| `world/game.gd` (`Game`) | La partida, en estáticos: ofrendas, sacrificios, devoción, XP y puntos de expansión, la Luna de Sangre y los tiburones comprados, las compras (`buy`, `unlock_power`...) y su guardado (`save_state` / `load_state`). `Game.reset()` borra todo lo de la partida; `Game.events` avisa lo que cambia; `Game.say` / `announce` muestran un cartel flotante. |
| `world/calamities.gd` (`Calamities`) | Los eventos al azar: cada tanto avisa con un cartel y pasa un brote de gripe, una lluvia de meteoritos (`Meteor.fall`), un terremoto (`Quake.strike`), visitantes (`VisitorBoat.arrive`) o un eclipse (`Sky.start_eclipse`). Se apagan con `Settings.random_events` (la Configuración). Lo crea `World` (`calamities`). |
| `ui/hud.gd` (`HUD`, grupo `"hud"`) | La interfaz: arma `TopBar` y `PowerBar`, abre los paneles (tienda, historial, carnet, cartel de la choza, árbol, pausa), lleva el modo del click, la pista y los carteles flotantes, y **muestra** la partida: escucha `Game.events`. No guarda nada. |
| `ui/top_bar.gd` (`TopBar`), `ui/power_bar.gd` (`PowerBar`) | La barra de arriba (el día, la XP, la isla, la tienda y el historial, el + de invocar con la devoción, las monedas) y la de abajo (el modo del click y los poderes, con `set_powers`). |
| `ui/controls.gd` (`Controls`) | Todas las teclas (`KEYS`), que registra en el InputMap por código, y cómo se nombran en los textos (`label`, `tip`). |
| `ui/ui_style.gd` (`UiStyle`) | El estilo de la interfaz: la paleta (`UiStyle.C_TEXT`, `C_PANEL`, el color de cada poder...) y las piezas (`label`, `button`, `box`, `window`, `outline`). |
| `ui/hud_icon.gd` (`HudIcon`), `ui/painter.gd` (`Painter`) | Los íconos vectoriales por nombre (y la moneda de los sacrificios), y el lienzo del `overlay` donde dibujan el rayo, el meteorito y el tornado. |
| `ui/` (el resto) | `shop`, `arrow_row` (`ArrowRow`: una fila que muestra de a N con flechas, la usan la barra de poderes y la tienda), `villager_card` (el carnet), `hut_card`, `family_tree`, `history_panel`, `title_menu`, `pause_menu`, `settings` y `settings_panel`, `i18n`, `debug_console` (F1, solo en debug). |
| `world/` (el resto) | `decoration` (todas, por `kind`; se crean con `Decoration.make(kind)`), `hut` (`Hut`, la choza: los que viven ahí, la obra hasta que está terminada, `start_building`, los nacimientos, el cartel y romperse), `campfire` (`Campfire`, la fogata: a qué hora se juntan, la ronda, las charlas, los bailes y los peces que se asan, `Campfire.Roast`), `garden` (`Garden`, la huerta: las plantas, el agua, qué tarea falta y el canasto, `Garden.Cob`; se guarda con la partida), `statue` (`Statue`, la estatua del dios: la fe a los que andan cerca, las escupidas y romperse), `dock` (`Dock`, el muelle: se acomoda en la orilla con `snap`) y `canoe` (`Canoe`, la canoa: en dos partes, con el que rema en el medio, y los golpes del tiburón), `visitor_boat` (`VisitorBoat`, la canoa de los visitantes: una `Canoe` con varios; mientras van arriba, `Villager.visiting()`, no cuentan ni se guardan), lo que rompen los poderes está en el grupo `"breakable"` (`Decoration.smash`), `decor_placer`, `altar`, `food` / `coconut` / `manna` / `fruit` / `fish` (las comidas; `Fruit` es la de la lluvia de comida; `Fish` es el pez que pescan), `grave` (`Grave`, las tumbas: se guardan con la partida), `sea` y `water.gdshader`, `water_area`, `sea_life` (`SeaLife`, los peces que saltan, los delfines y la ballena), `fireflies` (`Fireflies`, las luciérnagas de noche), `mist` (`Mist`, la niebla del amanecer), `batch` (`Batch`, junta muchas formas chicas en un solo dibujo), `hut_debris`, `wind` (`Wind`, cuánto y para dónde sopla: la brisa, el diluvio y el tornado; las palmeras y los arbustos se mecen con eso), `expand_marker`, `save_slots`. |
| `sky/` | `sky.gd` (reloj, día y noche, Luna de Sangre, eclipse), `sun` y `moon` (`Celestial`), nubes, estrellas, gaviotas y `rainbow` (`Rainbow`, el arcoíris de después del diluvio). |
| `audio/` | La música, `wow.wav` y `Synth.wav()`; cada clase sintetiza sus sonidos en sus `_make_*`. |
| `tests/`, `tools/ci/` | Los tests y lo que corre la CI con Godot (ver Tests y CI). No van en el juego exportado. |

## Cómo está hecho

- **Todo se crea por código** (`X.new()` y `add_child`); las únicas escenas son `world.tscn` y
  `villager.tscn`. La interfaz se arma con `UiStyle`: sus colores y sus piezas (`UiStyle.label`,
  `button`, `box`, `window`, `outline`). Un color o un estilo que se repite va ahí, no suelto en
  cada panel.
- **No hay autoloads: el estado global son `static var`.** De la partida: todo `Game`, y además
  `Villager.ids_issued`, `World.play_time`, `Relations`, `Tribe`, `Genealogy` y el agua del diluvio
  (`Storm.rain`...). "Menú principal" recarga la escena y los estáticos **sobreviven**: los borra
  `Game.reset()`, lo primero de `World._ready()`. Un `static var` nuevo con algo de la partida se
  borra ahí, o pasa de una partida a otra. Las opciones (`Settings`) persisten a propósito, y
  `World.anim_time` (el reloj de lo que se anima al dibujarse) no es de la partida. (Si está afuera
  y si se compró cada poder no es estático: es de cada nodo, `armed` y `unlocked`.)
- **Para cobrar, pagar o sumar**, `Game` (`Game.buy`, `Game.spend_devotion`, `Game.add_offerings`...),
  nunca el HUD. **Para un cartel flotante**, `Game.say(texto, posición en la pantalla, color)`, o
  `Game.announce(texto, color)` en el medio de la pantalla: no hace falta buscar el HUD.
- Al HUD (para lo que es de la interfaz: el `overlay` donde dibujan el rayo y el meteorito, el
  destello, las etiquetas, los modos del click) se llega con
  `get_tree().get_first_node_in_group("hud")`; a los aldeanos, con el grupo
  `"villager"`; a los poderes, con `Power.all()` (grupo `"power"`), y si hay uno apuntando (el
  click es para él), `Power.aiming()`. Para saber si un aldeano está vivo, `Villager.is_alive()`
  (el que se está ahogando cuenta como vivo: se lo puede rescatar); no lo escribas a mano.
- **Traducciones**: el texto en español es la clave. Todo texto visible nuevo va a `I18n.EN` con
  su traducción, y si sacás o cambiás un texto, sacá su clave vieja (`tools/check_i18n.py` avisa
  las dos cosas). `Label` y `Button` se traducen solos; los textos con formato usan
  `tr("... %d") % x`. No armes claves en tiempo de ejecución (`replace`, concatenar).
- **Guardado**: `ConfigFile` en `user://save_N.cfg` (3 ranuras). Se escribe y se lee con
  `SaveSlots.write` / `read`, que guardan a un `.tmp`, dejan la anterior como `.bak` y la usan si
  la partida no se puede leer. Tiene versión (`meta/version`, `SaveSlots.VERSION`); las partidas
  de antes no la tienen y se migran mirando qué claves tienen. Si cambiás el formato, subí la
  versión y seguí cargando las de antes. Cada aldeano se guarda con `Villager.to_dict()` /
  `from_dict()`, que le piden su parte a cada componente: un campo nuevo de un sistema del aldeano
  va en el `to_dict` / `from_dict` de su componente.
- **Teclas**: todas en `Controls.KEYS` (`ui/controls.gd`), que las registra en el InputMap por
  código; cada uno pregunta por su acción (`event.is_action_pressed(Controls.HISTORY)`; la de un
  poder es `"power_" + id`, ver `Power.action`). Los textos que nombran una tecla la sacan de ahí
  (`Controls.label`, `Controls.tip` o un `%s`), así que para cambiar una alcanza con cambiarla en
  `KEYS` y volver a armar la tabla del README (`python3 tools/controls_doc.py`; la CI avisa si
  quedó vieja). Una nueva va en `KEYS`, con lo que hace en el comentario (va a la tabla), y
  `tests/test_controls.gd` avisa si se pisa con otra.

## Tests y CI

La CI (`.github/workflows/checks.yml`) corre en cada push tres jobs:

- `checks`: gdlint, las traducciones (también que cada traducción tenga los mismos `%d` / `%s`) y
  que la tabla de teclas del README esté al día con `Controls`.
- `godot`: baja Godot 4.7.2 y, sin pantalla, compila todos los scripts
  (`tools/ci/check_scripts.gd`), corre los tests (`tools/ci/run_tests.gd`) y juega una partida sola
  (`tools/ci/smoke.gd`: aprieta las teclas y se fija que hagan lo suyo, juega de todo un poco, la
  guarda, la vuelve a cargar y compara cada aldeano).
  Falla si Godot escribe un error de script.
- `screens`: con una pantalla virtual saca 17 capturas de la interfaz (`tools/ci/screenshots.gd`),
  saca las mismas en el commit de antes del push y dice en el log cuáles cambiaron, dónde y cómo
  (`tools/ci/compare_screens.py`; al final, "Iguales: N de 17"). Si tocaste algo que se ve y no
  querías cambiarlo, tienen que dar todas iguales. Se puede correr a mano contra cualquier commit
  (el input `antes`). Las capturas quedan en el artefacto "capturas" de cada corrida.

Los resultados se miran con las herramientas de GitHub (`actions_list`, `get_job_logs`).

Un test nuevo va en `tests/test_algo.gd`: `extends "res://tests/test_case.gd"` y funciones
`test_*` con `check(cond, qué)` y `check_eq(lo_que_dio, lo_esperado, qué)`; `before_each` y
`after_each` si hacen falta. Cada test corre en una instancia nueva. Las pruebas que juegan usan la
ranura 9 (no pisan las de verdad) y una semilla fija; por eso lo que se anima al dibujarse usa
`World.anim_time` y no `Time.get_ticks_msec()`, y por eso no hay `randomize()`.

## Agregar un poder

Una clase hija de `Power` en `weapons/` que en `_init()` dice cómo es (id, nombre, si es bueno,
color, precio y sacrificios, sus textos: ver los comentarios de `Power`) y hace lo suyo en
`_use(at)` (el click), `_on_armed(on)` y, si hace falta, `_can_arm()` o `recharge()`. Se agrega en
`World._create_powers`, en su lugar de la barra, con su tecla en `Controls.KEYS` (`"power_" + id`),
su ícono en `HudIcon` y sus textos en `I18n.EN`; la barra, la tienda, el guardado y la consola lo
toman solos. Sus textos no nombran la tecla: la pista termina con "click derecho, %s o %s para
guardarlo" y el cartel de desbloqueado con "Sacalo con %s", y las pone `Power`. Si es malo (cuesta
sacrificios), su `locked_tooltip` es "Desbloquealo en la tienda (%d ofrendas y %d sacrificios)" (o
"Desbloqueala"). Si tiene variantes, seguí el patrón de `Charm` / `Miracle` (`Kind`, `KINDS` y
`make`). Sumale su sección al README.

## Archivos grandes

`villager.gd` (~2.000 líneas) y `shark.gd` (~1.200); `villager_rig.gd` anda cerca (~970). Un sistema nuevo
del aldeano va en su propio componente, como `VillagerFlu` o `VillagerMood` (están en el Mapa): un
`RefCounted` con `v` (el aldeano), que el aldeano crea en `_init()` y llama desde su loop. Lo que se
usa desde afuera, el aldeano lo reenvía (`is_zombie()`, la propiedad `spore`...), así no cambian los
que llaman. Adentro del componente, lo del aldeano va con `v.` (`v.dir`, `v.add_mood()`,
`v.global_position`) y sus constantes con `Villager.`; `self` es el componente, el aldeano es `v`.
