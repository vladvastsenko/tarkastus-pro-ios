import json
import re
import urllib.request
from pathlib import Path
# Pinned Cloud dictionaries are imported at build time, never at app runtime.
# Existing Pro-specific translations take priority.
BASE = "https://raw.githubusercontent.com/vladvastsenko/tarkastus-cloud-ios./38761c69c7d384093c45fda82351de8922cbb4d8/TarkastusCloud/"
ROOT = Path("TarkastusPro")
PATTERN = re.compile(r'^\s*("(?:\\.|[^"\\])*")\s*=\s*("(?:\\.|[^"\\])*")\s*;', re.M)
def parse(text):
    return {json.loads(k): json.loads(v) for k,v in PATTERN.findall(text)}
aliases = {
  "Company": "Yritys",
  "Business ID": "Y-tunnus",
  "Phone": "Puhelin",
  "Address": "Osoite",
  "Certificate": "Sertifikaatti",
  "Header": "Ylätunniste",
  "Footer": "Alatunniste",
  "Save": "Tallenna",
  "Material": "Tuoteperhe",
  "Take photo": "Ota kuva",
  "Choose photos": "Valitse kuva",
  "Export local backup": "Export backup",
  "Restore local backup": "Restore backup",
  "List private backups": "Load saved backups",
  "Choose backup": "Select backup",
  "Synchronize PDFs": "Synchronize",
  "Face ID / Touch ID protection": "Protect access with Face ID or Touch ID.",
  "Unlock Tarkastus Pro": "Unlock Tarkastus Cloud",
  "PDF technical language": "PDF language",
  "Archive error": "Error",
  "Parties and work dates": "Työmaa ja osapuolet",
  "Substrate and work conditions": "Alustat ja työolosuhteet",
  "Construction and dimensions": "Rakenteet ja mitat",
  "Inspection": "Tarkastus",
  "Materials": "Tuotteet",
  "Walls": "Seinä",
  "Floor": "Lattia",
  "Surface / location": "Tila / sijainti",
  "Saved drafts": "Tallennetut",
  "Shared PDFs": "PDF",
  "Customer phone": "Tilaajan puhelin",
  "Customer email": "Tilaajan sähköposti",
  "Installer": "Asentaja",
  "Installer certificate": "Asentajan sertifikaatti",
  "Installer phone": "Asentajan puhelin",
  "Installer email": "Asentajan sähköposti",
  "Work started": "Työn aloitus",
  "Work completed": "Työn päättyminen",
  "Wall substrate": "Seinäalusta",
  "Floor substrate": "Lattia-alusta",
  "Room temperature (°C)": "Lämpötila °C",
  "Air RH (%)": "Ilman kosteus %",
  "Substrate moisture (%)": "Alustan kosteus %",
  "Underfloor heating": "Lattialämmitys",
  "Threshold / drain lift (mm)": "Kynnys / kaivo mm",
  "Floor slopes": "Kaadot",
  "Wall area (m²)": "Seinä m²",
  "Floor area (m²)": "Lattia m²",
  "Required wall consumption per m²": "Seinän vaadittu menekki",
  "Required floor consumption per m²": "Lattian vaadittu menekki",
  "Wall consumption (l)": "Seinän menekki l",
  "Floor consumption (l)": "Lattian menekki l",
  "Wall dry film thickness (mm)": "Seinän kuivakalvo mm",
  "Floor dry film thickness (mm)": "Lattian kuivakalvo mm",
  "Required wall minimum thickness (mm)": "Seinän vähimmäispaksuus mm",
  "Required floor minimum thickness (mm)": "Lattian vähimmäispaksuus mm",
  "Inspector's finding": "Tulos",
  "Inspection date": "Tarkastuspäivä",
  "Inspector certificate": "Sertifikaatti",
  "Inspector phone": "Puhelin",
  "Inspector email": "Sähköposti",
  "Additional notes": "Lisätiedot"
}
common = ["Language","Security","Back","Continue","Cancel","Confirm","Choose your language","Email","Connect Google Drive","Disconnect","Check folder","Synchronize","Open Google Drive","Restore selected backup","Restore","Draw signature","Signature","Clear signature","Save signature","Draw your signature with your finger.","Google Drive","PDF","OK","Remove photo","Authentication failed.","Device authentication unavailable.","Unlock inspection reports","Invalid Google Drive response.","Google Drive request failed (HTTP %d).","Duplicate file or folder name in Google Drive.","Invalid file name.","Choose a private folder owned only by you, outside the company folder.","Uploaded: %d, downloaded: %d, conflicts preserved: %d","Private backup saved.","Backup restored.","Create backup","Restore backup","Tasoite","Pohjuste (primer)","Vedeneriste","Kaivotyyppi","Kaivolaippa / lattiakaivovahvike","Nurkkavahvike / vahvikenauha","Läpivientivahvike","Läpivientien tiivistysmassa","Kiinnityslaasti","Laatat","Seinäsaumaus","Lattiasaumaus","Elastinen saumausmassa"]
for path in sorted(ROOT.glob("*.lproj/Localizable.strings")):
    with urllib.request.urlopen(BASE + path.parent.name + "/Localizable.strings", timeout=30) as response:
        source = parse(response.read().decode("utf-8-sig"))
    old = parse(path.read_text())
    out = {}
    for key in common:
        if key not in source: raise ValueError(f"{path}: missing {key}")
        out[key] = source[key]
    for key, original in aliases.items():
        if original not in source: raise ValueError(f"{path}: missing {original}")
        out[key] = source[original]
    out["Unlock Tarkastus Pro"] = out["Unlock Tarkastus Pro"].replace("Cloud", "Pro")
    out.update(old)
    path.write_text("".join(json.dumps(k, ensure_ascii=False) + " = " + json.dumps(v, ensure_ascii=False) + ";\n" for k,v in sorted(out.items())))
    print(path.parent.name, len(out))
