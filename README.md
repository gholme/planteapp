# Planteøving

En enkel app for å lære plantenavn (latin ↔ norsk). Ren HTML/CSS/JavaScript uten avhengigheter
og uten byggesteg. Den virker offline og lagrer alt lokalt på enheten (localStorage).

## Innhold

| Fil / mappe | Hva |
|---|---|
| `www/` | Selve appen. Dette er alt som skal inn i APK-en. |
| `www/planter-data.js` | Original planteliste (genereres – ikke rediger for hånd). |
| `data/planter.json` | Master for plantelisten (124 kort, ryddet fra OCR-lista). |
| `Kontrolliste_planter.xlsx` | Kontrolliste for gjennomgang: Sjekk / Rettet / OK. |
| `tools/lag-datafil.ps1` | Lager `www/planter-data.js` fra `data/planter.json`. |
| `tools/server.ps1` | Liten lokal webserver for testing på PC. |
| `tools/lag-ikoner.ps1` | Lager app-ikonene i `www/icons/`. |
| `tools/hent-bilder.ps1` | Henter plantebilder fra Wikipedia/Commons til `www/img/` og lisensinfo til `data/bilder.json`. |
| `tools/hent-ekstrabilder.ps1` | Ekstra bilder, steg 1: finner kandidater (blad, blomst, frukt, bark) på Commons og lager kontaktark. Tar flere timer for alle planter. |
| `data/ekstrabilder/UTVALG.md` | Oppdraget som ble gitt til de som valgte bildene fra kontaktarkene (svar i `valg-del*.json`). |
| `tools/samle-valg.ps1` | Ekstra bilder, steg 2: gjør valgene («blad 3») om til Commons-filer i `data/ekstrabilder/valg.json`. |
| `tools/last-ekstrabilder.ps1` | Ekstra bilder, steg 3: laster ned valgte bilder til `www/img/ekstra/` med fotograf og lisens (`data/ekstrabilder/bilder.json`). |
| `tools/lag-ekstraoversikt.ps1` | Lager `data/ekstrabilder/oversikt.html` – alle ekstra bilder per plante, for kontroll. |
| `data/bilde-overstyring.json` | Velg et annet bilde for en plante (artikkel eller `File:`-navn på Commons). |
| `tools/kontaktark.ps1` | Lager oversiktsark over alle bildene for kontroll. |
| `tools/komprimer-bilder.ps1` | Krymper bildene (480 px, JPEG 78) – kjør etter nye bilder. |
| `data/planteinfo.json` | Planteinfo (høyde, blomstring, herdighet, kjennetegn …) med kilder per felt. Nøkkel = latinsk navn. |
| `tools/sjekk-planteinfo.ps1` | Kontrollerer planteinfo: kilde per felt, faste ordlister, ingen forkortelser i tekst som leses opp. |
| `data/sjekkliste.json` | Spørsmål til skolen om usikre planter (navn, sorter, type, herdighet). Vises som «❓ Spør på skolen». Fjern en linje når den er avklart, og kjør `lag-datafil.ps1`. |
| `data/nattjobb/` | Oppdrag, agentenes rådata og `RAPPORT.md` fra utfyllingen av planteinfo (navneavvik m.m.). |
| `tools/lag-infoliste.ps1` | Lager `Kontrolliste_planteinfo.xlsx` (verdier med kildenummer, kilder, usikre felt). |
| `.github/workflows/pages.yml` | Publiserer `www/` til GitHub Pages ved push til `main`. |
| `DEPLOY.md` | Steg for steg: konto, publisering og installasjon på telefon. |

## Teste på PC

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File tools\server.ps1
```

Åpne http://localhost:8765/ i nettleseren. Bruk mobilvisning i utviklerverktøyene (F12) for å se den som på telefon.

## Endre plantelisten

- **På telefonen:** Plantelisten → trykk på en plante → endre → Lagre. «＋ Ny» legger til.
  Endringene lagres bare på den telefonen. Bruk *Sikkerhetskopi → Kopier/Del* for å ta vare på dem.
- **I kildekoden (ny standardliste):** rediger `data/planter.json` og kjør
  `powershell -File tools\lag-datafil.ps1`. NB: en telefon som allerede har egne endringer
  beholder sin egen liste til man trykker «Gå tilbake til original planteliste».

## Bilder

Bildene kommer fra Wikipedia/Wikimedia Commons under fri lisens (fotograf og lisens vises under bildet og
på siden «Om bildene» i appen). Bytte et bilde:

1. Finn et bedre bilde på commons.wikimedia.org og kopier filnavnet (`File:...jpg`).
2. Legg det inn i `data/bilde-overstyring.json`, f.eks. `{ "Fagus sylvatica f. purpurea": "File:Fagus sylvatica purpurea.jpg" }`.
3. Kjør `powershell -File tools\hent-bilder.ps1 -Bare "Fagus sylvatica f. purpurea"` og deretter `tools\lag-datafil.ps1`.

## Funksjoner

- Tre øvingsmåter: flervalg (med bilde av hvert alternativ), skriv svaret (tåler små skrivefeil) og flashkort.
- 🔊 Opplesning av navn (nettleserens talesyntese, norsk stemme hvis telefonen har det). Kan leses opp automatisk.
  Latinske navn leses med italiensk stemme (nærmest skolelatin) hvis telefonen har en. Valget «Les latin med
  italiensk stemme» på startsiden slår det av. Uten italiensk stemme brukes den norske.
- Retning: latin → norsk, norsk → latin eller blandet. Filter på gruppe.
- Smart repetisjon (Leitner-bokser: 0, 1, 2, 4, 7, 14, 30 dager). Feil svar kommer igjen i samme økt.
- Når flere arter har samme norske navn (f.eks. «Prydkirsebær»), godtas alle riktige svar.
- Statistikk per gruppe, «vanskeligst»-liste og dager-på-rad.
- 📍 Min sone: velg herdighetssone H1–H8 (med lenke til klimasonekart.no, Hageselskapet) og se hvilke planter som
  tåler sonen. Kartet vises ikke i appen – det krever tillatelse fra Hageselskapet.
- 📷 Egne bilder: trykk ＋ på et plantebilde (eller i plantelisten) for å ta bilde eller velge fra galleriet.
  🗑 sletter egne bilder (med «Angre»). Originalbildene kan ikke slettes. I testen vises ＋ og 🗑 først etter svaret.
  Bildene krympes til maks 1024 px og lagres i IndexedDB på telefonen. De er ikke med i sikkerhetskopien ennå.
- Planter med egne bilder regnes som «Finnes på skolen»: eget filter i plantelisten og «Bare planter fra skolen»
  på startsiden. «Vis egne bilder i testen» velger egne bilder framfor Wikipedia-bildene.
- 🌱 Gjennomgang: først en side med samme filter som plantelisten og «Start gjennomgang». Deretter en enkel side
  med én plante om gangen og bildet over nesten hele skjermen. Trykk på bildet for å se det norske navnet, og trykk
  på navnet for å se det latinske. Sveip for å bla. «← Filter» går tilbake, og neste start fortsetter der du var.
  ☆/⭐ nede til høyre på bildet legger planten i «Usikker»-lista (planter Erik vil øve mer på). Lista har eget
  filter, et valg på startsiden («Bare Usikker-lista») og er med i sikkerhetskopien. Den gamle merkingen av
  usikre navn i lista heter nå «sjekk navn».
  Nederst på bildet ligger små bilder av blad, blomst, frukt og bark (der vi har dem). Trykk på et lite bilde for å
  gjøre det stort. Fjerne et dårlig ekstra bilde: slett bildet i `www/img/ekstra/` og kjør
  `lag-datafil.ps1` (bilder som mangler, tas ikke med).
- ❓ Spør på skolen: planter der kildene er usikre eller ikke stemmer med lista, har en boks med spørsmål på
  plantesiden og et eget filter i plantelisten. Svarene kan skrives i Merknad, eller i arket «Spør på skolen»
  i `Kontrolliste_planteinfo.xlsx`.
- Redigering av planter, eksport/import av liste og fremgang.

## Publisering

Appen publiseres med GitHub Pages og installeres fra Chrome på Android («Installer app»).
Se [DEPLOY.md](DEPLOY.md). Manifest og service worker (`www/manifest.webmanifest`, `www/sw.js`)
gjør den installerbar og offline-klar. Ikonene lages med `tools/lag-ikoner.ps1`.

### Oppdatere publiseringsstegene

`.github/workflows/pages.yml` bruker GitHubs egne actions, låst til bestemte commits (SHA) og bygget for Node 24.
Appen selv bruker ikke Node.js. Når GitHub varsler om utdaterte actions: finn nyeste release på
github.com/actions/<navn>/releases, bytt SHA og versjonskommentar, og pass på at `deploy-pages` og
`upload-pages-artifact` oppgraderes sammen.

## Alternativ: APK

Ikke gjort – bare aktuelt hvis man vil unngå nettadresse. Plan:

1. Installer Microsoft OpenJDK 21 (`winget install Microsoft.OpenJDK.21`).
2. Last ned Android SDK command-line tools, og installer `platform-tools`, `platforms;android-35`
   og `build-tools;35.0.0` med `sdkmanager` (f.eks. til `E:\Android\Sdk`).
3. Lag et lite Android-prosjekt (`android/`) med én `WebView`-aktivitet som laster `www/` fra assets
   via `WebViewAssetLoader` (gir stabil localStorage), med DOM storage på og tilbakeknapp koblet til
   nettleserhistorikken.
4. Bygg en signert release-APK med Gradle, og send `.apk` på e-post. På telefonen: åpne vedlegget,
   tillat «Installer ukjente apper» for e-post-/filappen, og installer.
