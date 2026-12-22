# Pip-Band 3000 M2 für Xiaomi Smart Band 9 Pro

Diese Fassung behält die native Hauptseite und das Always-on-Display. Die fünf Tabs schalten innerhalb des Zifferblatts um. STAT enthält keine zusätzlichen App-Shortcuts mehr. Beim Ausschalten oder erneuten Aufwecken kehrt die Navigation zu STAT zurück.

## Bauen

Getestet unter Linux mit Python 3.12 und der 64-Bit-Laufzeitbibliothek Lua 5.4. Python braucht keine externen Pakete. Lua muss 64-Bit-Ganzzahlen und Double verwenden. Unter Debian und Ubuntu heißt das Bibliothekspaket liblua5.4-0. Bei Bedarf LUA54 auf den absoluten Pfad der Bibliothek setzen. Das ausführbare Lua-Programm allein reicht nicht aus.

Im Projektverzeichnis ausführen

    python3 build.py

Der Build funktioniert offline und benötigt keine frühere Version. Er erzeugt build/main.lua, build/out.lua und nach bestandenen Prüfungen build/Pip-Band-3000-M2.bin. Nur die BIN mit Notify installieren. Bei einem fehlgeschlagenen Build keine ältere Datei aus build verwenden. M1 als Rückfallversion behalten. Der Testfall unavailable simuliert absichtlich ein fehlendes Datenmodul.

## Aufbau

- config.json enthält die neunstellige ID und den Titel.
- native/stat und native/aod enthalten die Positionen, Datenquellen und Zuordnungen. Die Reihenfolge der Anker bestimmt die Zeichenreihenfolge. Die Koordinaten numerischer Widgets beziehen sich auf die konfigurierte Textausrichtung.
- assets/native enthält die originalen binären Bildressourcen aus M1 einschließlich Ziffernfolgen, Animationen und Vorschaubild. Diese RLE-Dateien enthalten einen Xiaomi-Ressourcenkopf. Bildlisten enthalten mehrere Frames.
- assets/panels.json ordnet Ausschnitte der statischen Menüseiten ihren Positionen zu. assets/panels und assets/weather enthalten LVGL-Bilder mit vier Byte Header und BGRA-Pixeln. Beim Zuschneiden wurden nur gleichförmige Rand- und Leerflächen entfernt. Die freien Bereiche haben jetzt eine einheitliche dunkle Füllung. Statische Texte sind Teil der Bilder.
- lua/theme.lua bündelt Laufzeitfarben, Schrift, Displaymaße, Tabgrenzen und die Bezugsgrößen für Level und Distanz. Änderungen hier färben eingebettete Grafiken nicht um.
- lua/ui.lua verwendet Bilder, Texte und Balkensegmente wieder. Die Zahl der LVGL-Objekte wächst nur bis zum bisher größten Bedarf. Das kann nach der ersten Benutzung mehr Objekte im Speicher halten als eine einzelne kleine Seite.
- lua/datasource.lua verwaltet Werte und Abos. Erst beim Aufruf einer Detailseite werden benötigte Quellen angemeldet. Sind pause und resume sowie Tokens verfügbar, werden nicht benötigte Abos pausiert. Sonst bleiben sie registriert und aktualisieren nur den Zwischenspeicher. Ein unveränderter Wert löst keine neue Anzeige aus. Ein pausierter Wert kann bis zum nächsten Ereignis den letzten Stand zeigen.
- lua/pages enthält die Ansichten. SPECIAL verwendet Kalorienziel, SpO₂, Distanz relativ zu 10 km, Schlafscore, 100 minus Stress, Aktivitätsziel und Schrittziel. Die Attribute sind spielerische Anzeigen. DATAs Level beginnt bei 1 und steigt je 1000 Tagesschritte.
- lua/navigation.lua und lua/main.lua steuern Tabs und Bildschirmzustand. Die Module werden in der von build.py festgelegten Reihenfolge zu einem einzigen Lua-Chunk verbunden. Kein Dateisystemzugriff auf dem Band ist dafür erforderlich.
- compiler enthält den eigenständigen Packer und die Anbindung an Lua. tests prüft Navigation, Messwertänderungen, fehlende Werte, die Fälle mit und ohne Abo-Pausen und den gepackten Container. Fehler werden über print protokolliert, soweit die Firmware dies unterstützt.

## Herkunft und Grenzen

Die frühere Arbeitskopie wurde bei der automatischen Bereinigung entfernt. Die nativen Layouts und Assets wurden aus der getesteten M1 wiedergewonnen. Lua und Build wurden anhand des dokumentierten Entwicklungsstands neu erstellt. Das Projekt enthält alle Eingaben für M2, jedoch keine alten Grafikgeneratoren oder unbearbeiteten Ausgangsbilder. Ein Hardwaretest auf Firmware 2.1.59 steht aus. Die Tests simulieren LVGL und die Datenquelle, ohne Laufzeit, Speicherverbrauch oder Akkulaufzeit auf dem Band zu messen.
