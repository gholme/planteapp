# Oppdrag: velg ekstra plantebilder

Appen «Planteøving» hjelper en gutt som leser dårlig, Erik, med å lære plantenavn fra planteskolens liste.
Hver plante har allerede ett hovedbilde. Nå skal den få opptil fire ekstra bilder som vises i en stripe under
hovedbildet: **blad**, **blomst**, **frukt** og **bark**.

Du får en liste med kontaktark (JPEG-filer). Hvert ark gjelder én plante og har én rad per bildetype med opptil seks
kandidater, merket «blad 1», «blad 2» osv. Åpne hvert ark med Read-verktøyet og se på bildene.

## Velg slik
For hver type velger du **det ene beste bildet**, eller **ingen** (null) hvis ingen kandidat er god nok.
Et godt bilde:
- viser tydelig akkurat den plantedelen typen gjelder:
  - **blad:** nærbilde av friske, grønne blader (eller den normale bladfargen for sorten, f.eks. røde blader på
    blodbøk). Ikke visne høstblader, med mindre det er det eneste. Ett blad eller en kvist med blader er best.
  - **blomst:** nærbilde av blomstene, ikke hele treet på avstand.
  - **frukt:** frukt, bær, kongler eller frø slik de ser ut på planten (gjerne modne).
  - **bark:** stammen eller barken tett inntil (for busker kan det være greinene om vinteren).
- er et fotografi av en levende plante, skarpt og ikke for mørkt. Ikke tegninger, herbarieark, skjermbilder,
  bilder med mye tekst, bilder av insekter/sykdom som hovedmotiv, eller bilder der planten er bitte liten.
- ser ut til å være riktig plante. Hvis kategorien tydelig viser en annen plante eller en helt annen sort,
  velg ingen.
- Velg heller ingen enn et dårlig bilde. Det er bedre med to gode ekstra bilder enn fire middels.

Noen ark har bare én rad, «annet», med opptil tolv blandede bilder av planten. Da sorterer du selv: finn det beste
bladbildet, blomsterbildet osv. blant dem, og oppgi merket («annet 7») under riktig type.

Det er lov å velge et bilde fra en annen rad hvis det passer bedre (f.eks. et bladbilde som ligger under
«blomst»). Oppgi da riktig type og kandidatnummeret fra den raden det står i.

## Svar
Skriv svaret til filen du får oppgitt, som JSON med latinsk navn som nøkkel (nøyaktig som på arket):

```json
{
  "Carpinus betulus": { "blad": "blad 3", "blomst": null, "frukt": "frukt 1", "bark": "bark 2", "merknad": "Blomsterbildene viser hele trær." }
}
```

- Verdien er merket under bildet på arket («blad 3», «frukt 1» osv.), eller null.
- «merknad» er valgfri og kort, på norsk.
- Ta med alle plantene du fikk, også dem uten noen gode bilder (alle verdier null).
- Ikke gjør noe annet enn dette: ikke endre andre filer, ikke søk på nettet.
