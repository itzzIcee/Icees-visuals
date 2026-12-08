# Feed & Evolve

Ein Futter-Simulator auf einer hellen Block-Karte. Du wirfst Futter auf Tiere, triffst eine Timing-Leiste und verdienst Münzen. Tiere wachsen und entwickeln sich. Seltenere Tiere zahlen mehr. Mit Münzen kaufst du Würfe, Glück, Eier und neue Welten.

Franz schreibt keinen Code. Du musst dich **selbst in Roblox Studio anmelden**. Dieses Projekt veröffentlicht nichts auf deinem Konto und legt keine API-Keys an.

## So spielst du

1. In Roblox Studio anmelden (nur du kannst das).
2. Die Datei `roblox/build/FeedAndEvolve.rbxlx` öffnen.
   Liegt die Datei noch nicht da, einmal bauen (Befehl steht unten) oder per Rojo verbinden.
3. Oben auf **Play** drücken.
4. Auf ein Tier klicken oder tippen. Das Futter fliegt im Bogen dorthin.
   Der Knopf **THROW** wirft auf das nächste Tier in Reichweite.
5. Die Leiste links läuft hoch und runter. Wo der weiße Strich beim Klick steht, entscheidet die Futter-Qualität:
   - oben grün: **PERFECT** (doppelt Münzen, bei einem Lieblings-Treffer in der ersten Welt oft +20)
   - gelb: **GREAT**
   - orange: **OK**
   - unten rot: **MISS** (das Futter trifft trotzdem, die Münzen sind nur kleiner)
6. Unten das Futter wählen. Über jedem Tier steht, was es mag (`Loves …`). Lieblingsfutter gibt mehr Münzen und mehr Wachstum. Tasten 1–8 wählen das Futter.
7. Münz-Kugeln aufheben. **Auto Collect** lässt sie zu dir fliegen.
8. Rechts **Upgrades**, **Pets**, **Worlds** und **Index**.
   Am Stand **UPGRADES** oder **EGGS** die Taste **E** drücken, dann öffnet sich das passende Fenster.
9. Ein Tier mit voller Leiste entwickelt sich zur nächsten Seltenheit. Ziel ist, alle Tiere freizuschalten.
10. In der hinteren Ecke jeder Insel liegt ein türkiser Stein. Das ist das Geheimnis dieser Welt.
11. Das Portal am anderen Ende der Insel öffnet die nächste Welt, wenn du genug Münzen hast. Die Reihenfolge ist fest.
12. **Rebirth** setzt Münzen und Upgrades zurück, sobald du in diesem Leben genug verdient hast. Welten, Tiere im Index, Geheimnisse und Pets bleiben. Jeder Rebirth gibt einen dauerhaften Münz-Bonus.
    Oben links im Spielerlist stehen **Coins** und **Rebirths**.

### Seltenheiten

Common, Uncommon, Rare, Epic, Legendary, Mythic, Secret, Divine. Jede hat eine eigene Farbe, eine eigene Reaktion und einen eigenen Münz-Faktor.

### Upgrades

Wurfweite, Wurfgeschwindigkeit, Futter pro Wurf, Münz-Multiplikator, Glück (breitere grüne Zone und bessere Eier), Auto-Wurf (wirft selbst und zählt als GREAT), Futter-Vorrat, Auto-Collect.

### Pets

Eier kaufen, ein Pet einer Seltenheit ausbrüten, bis zu drei ausrüsten. Ausgerüstete Pets erhöhen die Münzen. Namen sind normale Begleiter, keine Memes.

### Welten

Green Forest, Desert World, Ice Kingdom, Jungle Island, Volcano World, Candy World, Space World, Secret Dimension. Jede Welt hat eigene Tiere, eigenes Futter, ein eigenes Aussehen und ein Geheimnis. Spätere Welten zahlen mehr.

### Speichern

Im lokalen Test bleibt der Fortschritt in der Sitzung. Ein DataStore-Speicher klappt erst, wenn das Place veröffentlicht ist und Studio-Zugriff auf API-Dienste hat. Dafür musst du nichts vorbereiten, und es wird nichts automatisch veröffentlicht.

## Rojo

Im Ordner `roblox`:

```bash
rojo serve
```

In Roblox Studio das [Rojo-Plugin](https://www.roblox.com/library/13916111004/Rojo) installieren, **Connect** drücken und mit `localhost:34872` verbinden. Danach **Play**.

Neu bauen, falls du die rbxlx nochmal erzeugen willst:

```bash
rojo build default.project.json -o build/FeedAndEvolve.rbxlx
```

Rojo liegt nicht auf dem Rechner? Die eine Zeile, die das Projekt baut, sobald Rojo installiert ist:

```bash
rojo build default.project.json -o build/FeedAndEvolve.rbxlx
```

Aktuelle Rojo-Version für Linux: Release von [rojo-rbx/rojo](https://github.com/rojo-rbx/rojo/releases).

## English

Feed & Evolve is a food-throwing simulator. Click an animal to throw food in an arc. The vertical bar only sets throw quality (PERFECT, GREAT, OK, MISS); it does not replace the throw. Match the food each animal loves, pick up coins, buy upgrades and eggs, and unlock eight worlds in order. Pets you equip boost coins. Rebirth resets coins and upgrades for a permanent multiplier.

Log into Roblox Studio yourself. Nothing here publishes to your account.

Open `roblox/build/FeedAndEvolve.rbxlx`, or from the `roblox` folder run `rojo serve` and connect the Rojo plugin. Rebuild with:

```bash
rojo build default.project.json -o build/FeedAndEvolve.rbxlx
```
