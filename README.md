# headphoneLogger
Track the connection status of a bluetooth device on mac and publish it to mqtt (Home Assistant)

## mqtt.sh anpassen

Damit das Skript deine Umgebung korrekt bedient, passe die Konfigurationsvariablen im Kopf von `mqtt.sh` an:

- `MQTT_HOST`/`MQTT_PORT`: Adresse und Port deines MQTT-Brokers (z. B. `homeassistant.local` und `1883`).
- `MQTT_USER`/`MQTT_PASS`: Zugangsdaten deines Brokers. Lass das Feld leer, wenn dein Broker keine Authentifizierung verlangt.
- `BASE_TOPIC`: MQTT-Topic-Präfix ohne abschließenden Slash, auf dem der Status der Kopfhörer veröffentlicht wird.
- `BT_MAC`: MAC-Adresse deiner Kopfhörer im Format `AA-BB-CC-DD-EE-FF` oder `AA:BB:CC:DD:EE:FF`.
- `INTERVAL`: Intervall in Sekunden, wie oft die Verbindung geprüft werden soll.
- `DISCOVERY_ID`: Eindeutige ID für Home-Assistant-Discovery (falls mehrere Geräte überwacht werden).

Speichere die Änderungen anschließend. Alternativ kannst du die Variablen auch beim Aufruf setzen, z. B.:

```bash
MQTT_HOST=dein-broker.local BT_MAC=AA-BB-CC-DD-EE-FF ./mqtt.sh
```
