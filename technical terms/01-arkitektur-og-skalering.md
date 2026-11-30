# Arkitektur og skalering

## Scale Out – Not Up

**Scale out** betyder at øge kapaciteten ved at tilføje flere instanser af en
komponent. **Scale up** betyder at give én instans flere ressourcer, for eksempel
flere CPU-kerner eller mere hukommelse.

Scale out kan give mere samlet kapacitet og mulighed for at fordele arbejdet.
Det kræver blandt andet, at systemet kan fordele requests, og at instanser ikke
er afhængige af lokal tilstand, som kun findes i én instans.

## Stateless systems

Et **stateless system** gemmer ikke brugerens eller requestens nødvendige
arbejdstilstand i den enkelte serviceinstans mellem requests. Tilstand, der skal
overleve et request, placeres typisk i en delt database eller en anden fælles
tjeneste.

Når flere ens API-instanser kan håndtere samme request, kan en load balancer
fordele trafikken mellem dem. I event booking-projektet ligger bookingdata i
databasen, ikke i API-processens hukommelse.

## Asynchronous design

**Asynchronous design** betyder, at en afsender ikke behøver vente på, at
modtageren færdiggør arbejdet, før afsenderen fortsætter. En kø eller besked kan
for eksempel adskille et request fra senere baggrundsarbejde.

Det kan mindske direkte afhængigheder mellem komponenter, men arbejdet bliver
sværere at følge, og svar kan komme senere. Det er derfor vigtigt at vide, om
brugeren skal have resultatet med det samme eller kan acceptere forsinkelse.

## AKF og skaleringskuben

**AKF** henviser her til AKF-skaleringsmodellen, som beskriver tre retninger at
skalere et system i: X, Y og Z. De tre akser er forskellige måder at fordele
arbejdet på; et system kan bruge mere end én akse.

| Akse | Grundidé | Eksempel |
|---|---|---|
| **X – kloning** | Kør flere ens kopier af samme komponent, og fordel requests mellem dem. | Flere API-replikaer bag en load balancer. |
| **Y – split efter funktion** | Del systemet op efter ansvar eller forretningsfunktion. | Adskil booking fra betaling, hvis de er selvstændige funktioner. |
| **Z – split efter data/request** | Fordel data og requests efter en nøgle, så hver del håndteres af en bestemt instans eller database. | Route en sektion til den database, der ejer den. |

Udtrykket **“Z-skalering per request”** i noterne beskriver routing af hvert
request ud fra dets nøgle. Requestet skal stadig route til den del, der ejer de
relevante data.

### X-skalering af kode

X-skalering passer, når én instans af en komponent ikke kan håndtere den ønskede
trafik, og flere kopier kan arbejde parallelt. Forudsætningerne omfatter
request-fordeling, tilstrækkelig kapacitet i afhængige systemer og helst en
stateless service.

En **load balancer** fordeler indgående requests mellem tilgængelige instanser.
En skeduleringsstrategi beskriver, hvordan den vælger en instans, for eksempel
round robin eller den instans, der aktuelt ser mindst belastet ud. Strategien
skal passe til systemets behov; den fjerner ikke flaskehalse i databaser eller
andre afhængigheder.

### Y-skalering af funktioner

Y-skalering deler et system efter funktion eller forretningsansvar. Det kan gøre
det muligt at udvikle og skalere funktioner mere uafhængigt. Til gengæld
introducerer det grænser og kommunikation mellem dele, som skal designes
bevidst.

### Z-skalering af data

Z-skalering opdeler data efter en **partitioneringsnøgle**. En router bruger
nøglen til at vælge den database eller instans, der ejer dataene. Det er nyttigt,
når ét datasæt eller én database bliver en flaskehals, og data kan opdeles
meningsfuldt.

Valget af nøgle betyder noget: data, der hører til samme operation, bør helst
kunne findes samme sted. I event booking-projektet bruges sektionen som nøgle,
så et køb routes til den database, der ejer sektionen.

### Skalering af databaser

Databaser kan skaleres **vertikalt** ved at give én database mere CPU,
hukommelse eller hurtigere lager. De kan skaleres **horisontalt** ved at
fordele læsninger eller data på flere instanser. Horisontal skalering ændrer
ofte arkitekturen mere end vertikal skalering.

AKF-skaleringskuben kan også bruges til at beskrive databaser:

- **X-akse:** flere kopier af data, ofte læsereplikaer. Det kan fordele
  læsebelastning, men øger ikke nødvendigvis kapaciteten til skrivninger.
- **Y-akse:** del databaser efter funktion eller dataansvar, for eksempel
  separate datalagre til forskellige forretningsområder.
- **Z-akse:** partitionér data efter en nøgle, så hver database ejer en del af
  datasættet. Det kaldes ofte **sharding**.

**Replikering** kopierer data fra én database til en eller flere replikaer.
Replikering kan give flere læsesteder eller hjælpe med tilgængelighed, men en
replika kan være lidt bagefter den primære database. Denne forsinkelse kaldes
**replikeringsforsinkelse**. En læsning fra en forsinket replika kan derfor give
et ældre svar end en læsning fra den primære database.

**Sharding** eller **partitionering** opdeler datasættet mellem databaser.
Det kan fordele både data og arbejde, men kræver routing til den rigtige shard
og gør operationer på tværs af shards mere komplicerede.

Der er trade-off mellem **skalerbarhed, performance og konsistens**. For
eksempel kan læsereplikaer øge læsekapaciteten, men introducere forsinkelse;
sharding kan fordele belastning, men gøre tværgående forespørgsler og
transaktioner sværere. Hvilket kompromis der er acceptabelt afhænger af, hvilke
svar systemet skal kunne garantere.

## Factory pattern til afkobling

Et **Factory pattern** samler oprettelsen af objekter ét sted. Kode, der bruger
objektet, behøver dermed ikke selv kende alle detaljer om, hvordan det
konstrueres.

Det kan afkoble brugen af et objekt fra dets oprettelse. Mønstret er nyttigt,
når oprettelseslogikken ellers ville være spredt ud eller gøre koden sværere at
ændre; det er ikke automatisk nødvendigt for enhver klasse.

## SMART-kriteriet

SMART bruges til at formulere mål, så det er tydeligt, hvad der skal opnås, og
hvordan man kan vurdere resultatet. I noterne er bogstaverne:

- **Specific** – præcist og afgrænset.
- **Measurable** – muligt at måle eller afgøre, om målet er nået.
- **Achievable** – muligt at opnå med de tilgængelige rammer.
- **Realistic** – realistisk i den konkrete situation.
- **Testable** – muligt at efterprøve.

## Build vs. Buy

**Build vs. Buy** er beslutningen om at udvikle en funktion selv eller købe
eller anvende en eksisterende løsning. Fokus på **kernekompetencer** betyder,
at gruppen især bør bygge det, der er centralt for systemets formål, og
overveje at købe eller genbruge ikke-centrale standardfunktioner.

Beslutningen handler ikke kun om udviklingstid: drift, integration, pris,
kontrol og afhængighed af leverandøren kan også være relevante.

## Det kan du pege på i projektet

- **X-skalering og stateless:** [k8s/api.yaml](../k8s/api.yaml) kører tre API-replikaer bag en Service. [api/Program.cs](../api/Program.cs) gemmer bookingtilstanden i Postgres, ikke i API-processen.
- **Z-skalering:** Routeren i [api/Program.cs](../api/Program.cs) vælger database ud fra sektionens id. [k8s/postgres-a.yaml](../k8s/postgres-a.yaml) og [k8s/postgres-b.yaml](../k8s/postgres-b.yaml) viser de separate databaser.
- **Begrænsning:** [docs/exam-project.md](../docs/exam-project.md) forklarer, at Minikube kører på én node. Demoen viser derfor skaleringsmekanismerne, ikke dokumenteret kapacitetsgevinst på flere maskiner.
- **Ikke implementeret i bookingprojektet:** Bookingens funktioner ligger samlet i én API. UI og API er separate programmer, men API'et er ikke delt op i selvstændige tjenester efter forretningsfunktion. Asynkront design og Factory pattern bruges heller ikke.

## Perspektivering

- **Asynkront design:** Det kan være nyttigt, hvis køb senere skal udløse langsomt ekstraarbejde, som ikke må forsinke svaret, for eksempel en kvitteringsmail. API'et kan sende en besked til en kø, som en baggrundsarbejder behandler. Selve købet bør fortsat afgøres synkront og atomisk, så serveren med det samme kan bekræfte eller afvise det.
- **Y-skalering:** Det betyder at dele systemet op efter funktion. I vores projekt kunne rigtig betaling for eksempel blive sin egen tjeneste, hvis den fik andre belastnings- eller driftskrav end booking. Så kunne betalingstjenesten skaleres for sig, men booking og betaling skulle kommunikere over netværket. I dag er betaling kun simuleret med en knap, så der er ikke en selvstændig betalingsfunktion at skalere. Til forskel fra Y-skalering tilføjer X-skalering flere kopier af den samme API, mens Z-skalering fordeler sektionernes data på flere databaser.
- **Factory pattern:** Indfør det først, hvis koden reelt skal vælge mellem flere implementeringer, for eksempel forskellige betalingsudbydere. Med én konkret databasevej ville en factory blot være et ekstra lag.
- **SMART og Build vs. Buy:** Brug SMART, når projektet får mål, der skal kunne måles, og Build vs. Buy, hvis der skal vælges mellem egenudvikling og en ekstern løsning, eksempelvis til rigtig betaling. De er beslutningsværktøjer, ikke funktioner, der skal tilføjes i koden.
