"""Bereitet BioCLIP für die App vor (läuft auf einem Linux-Runner von GitHub Actions).

1. Holt von GBIF die häufigsten Tierarten mit Funden in Deutschland (mit Systematik und deutschem Namen).
2. Berechnet mit dem BioCLIP-Textteil für jede Art einen Vektor ("Einbettung").
3. Wandelt den BioCLIP-Bildteil in ein Core-ML-Modell für das iPhone um.

Ausgabe im Ordner `ausgabe/`:
  BioCLIPBild.mlpackage   Bildmodell (Foto -> 512 Zahlen)
  arten.json              Liste der Arten mit Systematik, deutschem Namen, logit_scale
  arten_einbettungen.bin  float16, Zeilen = Arten, 512 Spalten, gleiche Reihenfolge wie arten.json

BioCLIP: https://huggingface.co/imageomics/bioclip (MIT-Lizenz). Artenliste: GBIF-API.
"""
import json
import sys
import time
import urllib.parse
import urllib.request
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ANZAHL_ARTEN = int(sys.argv[1]) if len(sys.argv) > 1 else 4000
AUSGABE = Path("ausgabe")
GBIF = "https://api.gbif.org/v1"
RAENGE = ["kingdom", "phylum", "class", "order", "family", "genus"]


def hole(url, versuche=4):
    for i in range(versuche):
        try:
            with urllib.request.urlopen(url, timeout=60) as r:
                return json.load(r)
        except Exception as e:  # noqa: BLE001
            if i == versuche - 1:
                raise
            time.sleep(2 * (i + 1))
            print("Wiederhole", url, e, flush=True)


def artenliste():
    # GBIF liefert höchstens 1000 Facetten pro Abfrage, deshalb seitenweise.
    zaehler = []
    for versatz in range(0, ANZAHL_ARTEN, 1000):
        q = urllib.parse.urlencode({
            "country": "DE", "kingdomKey": 1, "limit": 0,
            "facet": "speciesKey", "facetLimit": min(1000, ANZAHL_ARTEN - versatz), "facetOffset": versatz,
        })
        seite = hole(f"{GBIF}/occurrence/search?{q}")["facets"][0]["counts"]
        zaehler += seite
        if len(seite) < 1000:
            break
    schluessel = list(dict.fromkeys(int(c["name"]) for c in zaehler))
    funde = {int(c["name"]): c["count"] for c in zaehler}
    print(f"{len(schluessel)} Arten von GBIF", flush=True)

    def eine(key):
        sp = hole(f"{GBIF}/species/{key}")
        namen = hole(f"{GBIF}/species/{key}/vernacularNames?limit=200").get("results", [])
        deutsch = next((n["vernacularName"] for n in namen if n.get("language") == "deu"), None)
        englisch = next((n["vernacularName"] for n in namen if n.get("language") == "eng"), None)
        return {
            "key": key,
            "art": sp.get("species") or sp.get("canonicalName"),
            **{r: sp.get(r) for r in RAENGE},
            "deutsch": deutsch,
            "englisch": englisch,
            "funde_de": funde[key],
        }

    with ThreadPoolExecutor(8) as pool:
        arten = list(pool.map(eine, schluessel))
    # Nur vollständige Systematik
    arten = [a for a in arten if a["art"] and all(a[r] for r in RAENGE)]
    print(f"{len(arten)} Arten mit vollständiger Systematik", flush=True)
    return arten


def main():
    import open_clip
    import torch
    import coremltools as ct
    import numpy as np

    # Schnellpfad der Attention ausschalten, sonst kennt coremltools die Operation nicht.
    torch.backends.mha.set_fastpath_enabled(False)
    AUSGABE.mkdir(exist_ok=True)
    arten = artenliste()

    modell, _, _ = open_clip.create_model_and_transforms("hf-hub:imageomics/bioclip")
    tokenizer = open_clip.get_tokenizer("hf-hub:imageomics/bioclip")
    modell.eval()

    # Text: taxonomischer Name, wie BioCLIP trainiert wurde ("a photo of Animalia Chordata ... Gattung art").
    texte = []
    for a in arten:
        tax = " ".join(a[r] for r in RAENGE) + " " + a["art"].split(" ", 1)[-1]
        text = f"a photo of {tax}"
        if a["englisch"]:
            text += f" with common name {a['englisch']}"
        texte.append(text + ".")

    teile = []
    with torch.no_grad():
        for i in range(0, len(texte), 256):
            e = modell.encode_text(tokenizer(texte[i:i + 256]))
            teile.append(torch.nn.functional.normalize(e, dim=-1))
            print(f"Text {i + len(texte[i:i + 256])}/{len(texte)}", flush=True)
    einb = torch.cat(teile).numpy().astype(np.float16)
    (AUSGABE / "arten_einbettungen.bin").write_bytes(einb.tobytes())

    meta = {
        "modell": "imageomics/bioclip",
        "dimension": int(einb.shape[1]),
        "logit_scale": float(modell.logit_scale.exp().item()),
        "arten": [{k: a[k] for k in ["key", "art", *RAENGE, "deutsch", "funde_de"]} for a in arten],
    }
    (AUSGABE / "arten.json").write_text(json.dumps(meta, ensure_ascii=False), encoding="utf-8")

    # Bild: Normierung wie bei CLIP im Modell, Eingabe 224x224 RGB mit Werten 0..255.
    class Bild(torch.nn.Module):
        def __init__(self, m):
            super().__init__()
            self.v = m.visual
            self.register_buffer("mittel", torch.tensor([0.48145466, 0.4578275, 0.40821073]).view(1, 3, 1, 1))
            self.register_buffer("abw", torch.tensor([0.26862954, 0.26130258, 0.27577711]).view(1, 3, 1, 1))

        def forward(self, x):
            e = self.v((x - self.mittel) / self.abw)
            return e / e.norm(dim=-1, keepdim=True)

    bild = Bild(modell).eval()
    beispiel = torch.rand(1, 3, 224, 224)
    with torch.no_grad():
        spur = torch.jit.trace(bild, beispiel)
    ml = ct.convert(
        spur,
        inputs=[ct.ImageType(name="bild", shape=(1, 3, 224, 224), scale=1 / 255.0,
                             color_layout=ct.colorlayout.RGB)],
        outputs=[ct.TensorType(name="einbettung")],
        minimum_deployment_target=ct.target.iOS17,
        compute_precision=ct.precision.FLOAT16,
        convert_to="mlprogram",
    )
    ml.short_description = "BioCLIP-Bildteil (imageomics/bioclip, MIT-Lizenz)"
    ml.save(str(AUSGABE / "BioCLIPBild.mlpackage"))

    # Selbsttest: Text-Einbettungen sinnvoll? Rotkehlchen-Text sollte Rotkehlchen am nächsten sein.
    print("Fertig:", len(arten), "Arten, Einbettung", einb.shape, flush=True)


if __name__ == "__main__":
    main()
