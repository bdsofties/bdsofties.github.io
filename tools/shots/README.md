# Snímky her pro web / Game screenshots for the website

Jeden příkaz vyrenderuje snímky přímo z repozitářů her na GitHubu (větev `main`)
a uloží je do `shots/` ve formátu, který web používá.

```bash
tools/shots/make_shots.sh              # všechny čtyři hry
tools/shots/make_shots.sh wk idle      # jen vybrané: wk, idle, darkstep, rpg
BRANCH_darkstep=update-1.4 tools/shots/make_shots.sh darkstep   # jiná větev
```

Potřebuje `git`, `curl`, `unzip`, `xvfb-run` a Python s Pillow. Godot (výchozí
4.7.2, jde změnit přes `GODOT_VERSION`) se stáhne jednou do `$SHOTS_CACHE`
(výchozí `/tmp/bds-shots`). Hry se klonují mělce do cache, takže druhý běh je rychlý.
Celý běh pro všechny hry trvá asi dvě minuty.

| soubor | co dělá |
|---|---|
| `make_shots.sh` | stáhne Godot a hry, spustí skripty níže, zavolá `finish.py` |
| `wk_shots.gd` | Warring Kingdoms: menu, mapa (na web jde měsíční event, `EVENT_MONTH`), město, série snímků bitvy (1920x1080) |
| `idle_shots.gd` | Idle Kingdoms: Goldcrest ve dne, eventové kouzlo (Popelaví v noci), eventový obchod, Gravenmoor v noci (1080x1920). Spouští se jako dočasný autoload v kopii hry. |
| `darkstep_shots.gd` | Darkstep: menu, běh (hloubka 47, skutečné tahy), boss v Proměnlivých síních, výběr výhody (1080x1920) |
| `rpg_shots.gd` | RPG (repozitář `ebon-threads-rpg`): mapa ve dne, v noci a v zimě, vesnice, souboj (1920x1080), bez textu úkolů, aby neprozrazovaly příběh |
| `finish.py` | vybere snímky, zmenší je (WK a RPG 720x405, ostatní 540x960) a uloží jako webp do `shots/` |

Pravidla: anglické UI, karty v Darkstepu zůstávají skryté jako ve hře, žádné
uložené hry se nepřepisují (každá hra běží s čistým `user://`). Když se změní
názvy v kódu hry a skript spadne, oprav skript tady; hry samotné se neupravují.
Když přidáš nebo přejmenuješ snímek, uprav `finish.py` a seznam `gallery` v `index.html`.
