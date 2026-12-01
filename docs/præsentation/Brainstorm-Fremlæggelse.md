# Brainstorm: hvad kunne fremlæggelsen bestå af?

Fremlæggelsen er individuel og varer 5-10 minutter ifølge [eksamensrammen](../assignment.md). [Eksamensprojekt-PDF'en](eksamensprojektet_v1_0.pdf) angiver ikke varigheden. Her er fire mulige måder at bygge fremlæggelsen op på; under hvert slide er forslag til konkret materiale fra projektet.

### Fælles eksamensåbning

PDF'en lægger op til denne rækkefølge: kort demo af systemet i drift, derefter kort præsentation af arkitektur, kodebase og driftsmiljø. UML class-, object- og deploy-diagrammer forventes som del af arkitekturvisningen. Brug denne fælles åbning først i alle fire forløb; saml eller fordel den på slides efter behov.

- **Kort demo:** Vis et køb fra [booking-UI'et](../../ui/Book.razor) og følg evt. requesten i [API-koden](../../api/Program.cs).
- **Arkitektur og driftsmiljø:** Brug [deployment-diagrammet](../visuals/deployment-diagram-v3.drawio.svg) og [Minikube-kortet](../visuals/k8s-minikube-map-v2.svg). Vis, hvor X-skalering, Z-skalering af databasen, overvågning og caching indgår.
- **Kode og UML:** Brug [class-diagrammet](../visuals/class-diagram-v4.drawio.svg), [deployment-diagrammet](../visuals/deployment-diagram-v3.drawio.svg), [buy-flowet](../visuals/buy-without-hold-flow.svg) og [API-koden](../../api/Program.cs). Eksamensrammen forventer også et object-diagram; det findes ikke som et færdigt diagram endnu, så lav det ud fra ét konkret køb.

PDF'en siger, at performance-tests kan laves, hvis det giver mening — den gør dem ikke til et generelt krav. I dette projekt er målingerne valgt som evidens. Scenario 10 måler samspillet mellem X- og Z-skalering, Redis og en blandet læse-/købsbelastning. Her blev mere end 5 % af købene droppet fra 6500 req/s, men k6 ramte også sin grænse på 30 VUs; fremlæg derfor resultatet med den begrænsning, ikke som en sikker måling af systemets købskapacitet. Brug de separate scenarietests, når pointen er at undersøge et enkelt princip.

Projektet er eksamensgrundlag, ikke selve bedømmelsen, og der skal ikke afleveres en rapport eller et system. Hold derfor selv en projektovergang fokuseret på de valg, du vil forklare og forsvare.

## Eksempel 1: Gennemgang af projektet

Efter den fælles åbning går du fra jeres valg til resultaterne og erfaringerne.

1. **Hvilke valg formede projektet?** Hvilke dele af systemet og arkitekturen var vigtigst?\
   *Projektmateriale:* [Projektbeslutningerne](../exam-project.md) og [buy-flowet](../visuals/buy-without-hold-flow.svg).
2. **Hvilke principper brugte vi — og hvorfor?** Knyt hvert princip til et konkret designvalg.\
   *Projektmateriale:* “Menu principles” i [projektbeslutningerne](../exam-project.md) og relevante dele af [API-koden](../../api/Program.cs).
3. **Hvad viste vores erfaringer?** Hvad fungerede, hvad gjorde ikke, og hvad overraskede jer?\
   *Projektmateriale:* [Måleresultater](../metrics/results.md), fx [X-skalering](../metrics/images/3-x-scaling-api/sc3.png) eller [Redis-cache](../metrics/images/5-redis-cache/sc5.png).
4. **Hvad lærte vi?** Slut med projektets vigtigste styrke og begrænsning.\
   *Projektmateriale:* [Fejlkilder i testene](../metrics/error-sources.md) og én-node-begrænsningen i [projektbeslutningerne](../exam-project.md).

## Eksempel 2: Ét arkitekturprincip som hovedhistorie

Vælg et princip, og byg fortællingen efter den fælles åbning op omkring, hvad det skulle løse, og hvad I fandt ud af.

1. **Hvad skulle princippet løse?** Knyt princippet til et konkret problem i systemet.\
   *Projektmateriale:* [Principmenuen og projektets mål](../exam-project.md) sekä [eksamenskravene](../assignment.md).
2. **Hvordan blev det implementeret?** Følg den relevante mekanisme fra arkitekturen ind i koden.\
   *Projektmateriale:* [Class-diagram](../visuals/class-diagram-v4.drawio.svg), [deployment-diagram](../visuals/deployment-diagram-v3.drawio.svg) og [API-kode](../../api/Program.cs).
3. **Hvilken evidens har vi?** Vis en måling, test eller konkret tilstand, der belyser princippet.\
   *Projektmateriale:* Den relevante del af [måleresultaterne](../metrics/results.md), [testscenarierne](../metrics/test-scenarios.svg) eller [buy-flowet](../visuals/buy-without-hold-flow.svg).
4. **Hvad kan jeg konkludere?** Vurdér resultatet og hvad testen ikke kan bevise.\
   *Projektmateriale:* [Testbeskrivelsen](../metrics/test-description.md), [kendte fejlkilder](../metrics/error-sources.md) og din valgte pointe fra [projektbeslutningerne](../exam-project.md).

Mulige hovedprincipper: skalering, caching, fejlisolering eller korrekthed i køb.

## Eksempel 3: En virkelighedsnær case fra start til slut

Scenario 10 viser samspillet mellem X- og Z-skalering, Redis og en realistisk blandet belastning.

1. **Casen:** Hvilken situation og belastning skal systemet håndtere?\
   *Projektmateriale:* Brug scenario 10's belastning: 90 % læsninger, 10 % køb, 40 sektioner og fem populære sektioner. Se [resultaterne](../metrics/results.md) og [buy-flowet](../visuals/buy-without-hold-flow.svg).
2. **Hele løsningen:** Hvilke principper er aktive, og hvor indgår de?\
   *Projektmateriale:* [Deployment-diagram](../visuals/deployment-diagram-v3.drawio.svg), [Minikube-kort](../visuals/k8s-minikube-map-v2.svg) og principmenuen i [projektbeslutningerne](../exam-project.md).
3. **Hvad viste den samlede måling?** Vis hvordan systemet håndterede casen, og hvor begrænsningerne viste sig.\
   *Projektmateriale:* [Scenario 10-resultaterne](../metrics/results.md) og [Grafana-grafen](../metrics/images/10-realistic-mix/sc10.png). Købsp95 var under 200 ms, men k6 droppede over 5 % af købene fra 6500 req/s efter at have ramt sin grænse på 30 VUs.
4. **Hvad lærte vi om helheden?** Hvilke principper hjalp, hvilke tradeoffs blev tydelige, og hvad ville I ændre?\
   *Projektmateriale:* [Fejlkilder og begrænsninger](../metrics/error-sources.md) samt de oprindelige valg i [projektbeslutningerne](../exam-project.md).

## Eksempel 4: Fra måling til forklaring

Efter den fælles åbning kan fremlæggelsen tage udgangspunkt i et resultat, der overraskede dig.

1. **Fundet:** Hvad viste målingen, og hvad havde du forventet?\
   *Projektmateriale:* Vælg et scenarie i [testoversigten](../metrics/test-scenarios.svg), og find tallet i [måleresultaterne](../metrics/results.md) eller en Grafana-graf, fx [X-skalering](../metrics/images/3-x-scaling-api/sc3.png).
2. **Forklaringen:** Hvilke arkitekturvalg og hvilken kode kan forklare resultatet?\
   *Projektmateriale:* [Deployment-diagram](../visuals/deployment-diagram-v3.drawio.svg), [class-diagram](../visuals/class-diagram-v4.drawio.svg) og [API-kode](../../api/Program.cs).
3. **Hvor stærk er evidensen?** Hvad fortæller testen — og hvad kan den ikke vise?\
   *Projektmateriale:* [Testbeskrivelsen](../metrics/test-description.md), [fejlkilderne](../metrics/error-sources.md) og relevante grafer i [metrics/images](../metrics/images/).
4. **Hvad lærte vi?** Hvad ændrede forskellen mellem forventning og resultat ved din forståelse af løsningen?\
   *Projektmateriale:* [Måleresultaterne](../metrics/results.md), [projektbeslutningerne](../exam-project.md) og testens begrænsninger i [fejlkilderne](../metrics/error-sources.md).

Hold fortællingen smal: vælg de principper, kodeeksempler og resultater, der hjælper med at besvare fremlæggelsens hovedspørgsmål.
