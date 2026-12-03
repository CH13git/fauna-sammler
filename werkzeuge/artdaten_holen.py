"""Holt Zusatzdaten für das Artenlexikon von GBIF (läuft auf GitHub Actions, Linux).

Eingabe:  arten.json (aus dem Release bioclip-v1)
Ausgabe:  artdaten.json  {"<gbif key>": {...}}
  monate   Funde in Deutschland je Monat (Jan..Dez) -> Saison-Steckbrief
  stadien  gemeldete Lebensstadien mit Anzahl (z. B. Larva, Pupa, Adult) -> Entwicklungen
  iucn     weltweite IUCN-Einstufung (LC, NT, VU, EN, CR, EW, EX, DD), falls vorhanden
  sterne   Seltenheit 1..5 aus der Zahl der Funde in Deutschland (5 = am seltensten)
  bild     ein frei lizenziertes Beispielfoto (CC0 oder CC BY) mit Urheber und Lizenz
"""
import json
import sys
import time
import urllib.error
import urllib.parse
import urllib.request
from concurrent.futures import ThreadPoolExecutor

GBIF = "https://api.gbif.org/v1"


def hole(url, versuche=8):
    for i in range(versuche):
        try:
            with urllib.request.urlopen(url, timeout=60) as r:
                if r.status == 204:
                    return None
                return json.load(r)
        except urllib.error.HTTPError as e:
            if e.code in (404, 204):
                return None
            if i == versuche - 1:
                raise
            # 429 = zu viele Anfragen: länger warten (Retry-After beachten)
            warte = int(e.headers.get("Retry-After", 0) or 0) if e.code == 429 else 0
            time.sleep(max(warte, 5 * (i + 1) if e.code == 429 else 2 * (i + 1)))
        except Exception:  # noqa: BLE001
            if i == versuche - 1:
                raise
            time.sleep(2 * (i + 1))


def eine(key):
    try:
        return _eine(key)
    except Exception as e:  # noqa: BLE001  einzelne Fehler nicht den ganzen Lauf abbrechen lassen
        print("Fehler bei", key, e, flush=True)
        return key, {"monate": [0] * 12, "stadien": {}, "iucn": None, "bild": None}


def _eine(key):
    q = urllib.parse.urlencode([
        ("country", "DE"), ("speciesKey", key), ("limit", 0),
        ("facet", "month"), ("facet", "lifeStage"), ("facetLimit", 20),
    ])
    d = hole(f"{GBIF}/occurrence/search?{q}") or {}
    monate = [0] * 12
    stadien = {}
    for f in d.get("facets", []):
        if f["field"] == "MONTH":
            for c in f["counts"]:
                m = int(c["name"])
                if 1 <= m <= 12:
                    monate[m - 1] = c["count"]
        elif f["field"] == "LIFE_STAGE":
            for c in f["counts"]:
                if c["count"] >= 3:
                    stadien[c["name"]] = c["count"]

    iucn = hole(f"{GBIF}/species/{key}/iucnRedListCategory") or {}

    q = urllib.parse.urlencode([
        ("speciesKey", key), ("mediaType", "StillImage"), ("limit", 1),
        ("license", "CC0_1_0"), ("license", "CC_BY_4_0"), ("country", "DE"),
    ])
    bild = None
    erg = (hole(f"{GBIF}/occurrence/search?{q}") or {}).get("results", [])
    if erg:
        o = erg[0]
        media = [m for m in o.get("media", []) if m.get("identifier")]
        if media:
            m = media[0]
            lizenz = o.get("license", "")
            bild = {
                "url": m["identifier"],
                "urheber": m.get("rightsHolder") or m.get("creator") or o.get("recordedBy") or "",
                "lizenz": "CC0" if "zero" in lizenz else ("CC BY 4.0" if "by/4.0" in lizenz else lizenz),
                "quelle": f"https://www.gbif.org/occurrence/{o['key']}",
            }
    return key, {"monate": monate, "stadien": stadien, "iucn": iucn.get("code"), "bild": bild}


def main():
    arten = json.load(open(sys.argv[1], encoding="utf-8"))["arten"]
    with ThreadPoolExecutor(3) as pool:
        daten = dict(pool.map(eine, [a["key"] for a in arten]))

    # Seltenheit: nach Funden sortiert in fünf gleich große Gruppen (häufigste = 1 Stern).
    nach_funden = sorted(arten, key=lambda a: -a["funde_de"])
    for i, a in enumerate(nach_funden):
        daten[a["key"]]["sterne"] = 1 + (5 * i) // len(nach_funden)

    json.dump({str(k): v for k, v in daten.items()}, open("artdaten.json", "w", encoding="utf-8"), ensure_ascii=False)
    mit_bild = sum(1 for v in daten.values() if v["bild"])
    gefaehrdet = sum(1 for v in daten.values() if v["iucn"] in ("VU", "EN", "CR"))
    fehler = sum(1 for v in daten.values() if not any(v["monate"]))
    print(f"Ohne Monatsdaten (Fehler oder keine Funde): {fehler}", flush=True)
    print(f"Fertig: {len(daten)} Arten, {mit_bild} mit Bild, {gefaehrdet} weltweit gefährdet", flush=True)


if __name__ == "__main__":
    main()
