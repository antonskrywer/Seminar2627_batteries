# Seminar2627_batteries

Kurze psychTestR-Testbatterien für das Seminar „Musikalische Entwicklung und
ihre Messbarkeit“ (WS 26/27). Die Studierenden führen sie im Seminarraum durch,
die Ergebnisse erscheinen im Lernmonitor (`../learning_monitor`).

## Batterien

| Ordner | Test | Ablauf | Wert im Monitor |
|---|---|---|---|
| [`jaj_battery/`](jaj_battery/) | Johann und Johanna Gedächtnistest (`JAJ`), visuell-räumliches Arbeitsgedächtnis, adaptiv | Matrikelnummer → Begrüßung, Übung, 16 Items → Schluss | `JAJ$ability` (IRT-Fähigkeitswert) |
| [`bds_battery/`](bds_battery/) | Backwards Digit Span (`BDS`), Ziffernfolgen rückwärts | Matrikelnummer → Begrüßung, Übung, 18 Items → Schluss | `BDS$score` (Anteil richtiger Antworten, 0–1) |
| [`tom_battery/`](tom_battery/) | Fragebogen zur Selbsttheorie der Musikalität (`psyquest::TOM`), 12 Items | Matrikelnummer → Durchgang (1, 2, 3, 4 oder öfter) → Instruktion, 12 Items → Schluss | `TOM$Incremental`, `TOM$Entity` (Skalenmittel 1–5), Durchgang `TOM_RUN$run` |
| [`miq_battery/`](miq_battery/) | Intelligenztest (`MIQ`), adaptiv | Matrikelnummer → Durchgang (1, 2, 3, 4 oder öfter) → Begrüßung, Übung, 12 Items → Schluss | `MIQ$ability` (IRT-Fähigkeitswert), Durchgang `MIQ_RUN$run` |
| [`perception_battery/`](perception_battery/) | Hausaufgabe: drei adaptive Hörtests, Beat-Wahrnehmung (`cabat`, 20 Items), Rhythmuswahrnehmung (`RAT`, 14 Items), Intonationswahrnehmung (`mpt`, 20 Items) | Matrikelnummer → Begrüßung, Kopfhörer-Hinweis, Lautstärke → je Test „Teil x von 3“, Übung, Items → Rückmeldung (Prozentrang je Test) | `BAT$ability`, `RAT$ability`, `MPT$ability` (IRT-Fähigkeitswerte) |

### Besonderheiten der Wahrnehmungsbatterie

- Sie ist eine Hausaufgabe (eigenes Gerät, Kopfhörer). Wer abbricht, macht
  mit derselben Matrikelnummer weiter, wenn die letzte Sitzung nicht beendet
  und höchstens 7 Tage alt ist (`resume_days` in `app.R`). Fortgesetzt wird
  beim ersten noch nicht gespeicherten Test, der von vorn beginnt; vorher
  kommt noch einmal die Lautstärkeseite. Die Logik stammt aus `jmsbattery`
  0.3.1 (Resume-Punkte statt psychTestRs rohem Element-Index).
- Nach einer beendeten Sitzung beginnt dieselbe Matrikelnummer einen neuen
  Durchgang (eigene Ergebnisdatei).
- Die Rückmeldung am Ende zeigt pro Test den Prozentrang
  `pnorm(ability)` (1–99). Das ist eine Näherung an die
  Kalibrierungsstichprobe des Tests, kein Vergleich mit dem Seminar.

- Standardlänge der Pakete, keine Rückmeldung im Test, Ansprache mit „Du“
  (der TOM-Text selbst ist die psyquest-Fassung mit kleinem „du“).
- Den TOM füllen die Studierenden in einer Sitzung zweimal aus, am Anfang und
  am Ende. Sie geben an, zum wievielten Mal, das letzte Jahr eingerechnet.
  Der Monitor zeigt den Durchgang in der Übersicht; Anfang und Ende bestimmt
  er aber aus der Uhrzeit, nicht aus der Angabe.
- Den MIQ machen die Studierenden einmal, mit 12 Items (Paket-Standard: 5)
  und immer mit Übung. Auch hier geben sie an, zum wievielten
  Mal, alle früheren Male eingerechnet. MIQ ist nicht öffentlich und nur auf
  dem Dots-Server installiert; lokal zeigt die App an seiner Stelle eine
  Platzhalterseite.
- Die ID ist die Matrikelnummer, wie in den Lernprotokollen. Eine eigene
  ID-Seite ersetzt `get_p_id()`, damit eine Wiederholung eine neue Sitzung
  beginnt, statt die alte fortzusetzen.
- BDS ist nicht adaptiv und schätzt keinen Fähigkeitswert. Deshalb zeigt der
  Monitor den Anteil richtiger Antworten.

## Starten

Arbeitsverzeichnis ist die Projektwurzel:

```r
shiny::runApp("jaj_battery")
shiny::runApp("bds_battery")
shiny::runApp("tom_battery")
shiny::runApp("miq_battery")
shiny::runApp("perception_battery")
```

Benötigte Pakete: `psychTestR`, `psychTestRCAT`, `JAJ`, `BDS`, `psyquest`
(GitHub: `klausfrieler/JAJ`, `klausfrieler/BDS`, `klausfrieler/psyquest`),
für den MIQ zusätzlich `MIQ` (nicht öffentlich, nur auf dem Server), für die
Wahrnehmungsbatterie `cabat`, `RAT` und `mpt` (GitHub: `pmcharrison/cabat`,
`klausfrieler/RAT`, `pmcharrison/mpt`).

## Dots-Server

Die Apps laufen unter `/musikalische_entwicklung_messen/JAJ/`,
`/musikalische_entwicklung_messen/BDS/`, `/musikalische_entwicklung_messen/TOM/`,
`/musikalische_entwicklung_messen/MIQ/` und
`/musikalische_entwicklung_messen/PERCEPTION/`.
Schritt für Schritt: [DEPLOY.md](DEPLOY.md).

- Admin-Passwort wie bei den Lernprotokollen aus `PROTOCOL_ADMIN_PASSWORD`
  (`/home/shiny/.Renviron`).
- Der Lernmonitor findet die Ergebnisse jeder Batterie unter
  `/srv/shiny-server/musikalische_entwicklung_messen/*/output/results` von selbst
  (Standard von `MONITOR_TEST_DIRS`).

Ergebnisse (`output/`) gehören nicht ins Repository.
