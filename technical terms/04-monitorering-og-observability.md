# Monitorering og observability

## Design to Be Monitored

**Design to Be Monitored** betyder, at systemet fra starten udformes, så det
kan give de signaler, man skal bruge for at forstå dets tilstand og opdage
problemer.

En **KPI** (Key Performance Indicator) er en måling, der hjælper med at vurdere,
om et vigtigt mål bliver nået. En KPI bør knyttes til en konkret bruger- eller
driftsmæssig effekt, ikke kun til en måling, der er let at indsamle.

En **evolutionær overvågningsramme** udvikles sammen med systemet: når
funktioner, trafik eller risici ændres, kan målinger, dashboards og alarmer også
ændres. Overvågning er dermed ikke kun en engangsopsætning.

**Statiske tærskelværdier** er faste grænser, som udløser en alarm, når en
måling går over eller under grænsen. De er enkle at forstå, men en fast grænse
kan være for følsom eller for langsom til at reagere, hvis belastningen varierer.

## Observability: metrics, traces og logs

**Observability** handler om at bruge information fra systemets output til at
forstå, hvad der foregår indeni. De tre almindelige signaltyper supplerer
hinanden:

- **Metrics (metrikker)** er tal over tid, for eksempel request-rate,
  svartider og antal fejl.
- **Traces (traces/spor)** viser forløbet af en request gennem en eller flere
  komponenter.
- **Logs (logfiler)** er hændelser med detaljer, som kan hjælpe med at forklare,
  hvad der skete.

**Applikationsovervågning** indsamler og viser signaler fra selve applikationen,
for eksempel dens svartider, fejl og afhængigheder.

## Instrumentering og OpenTelemetry

**Instrumentering** er kode eller biblioteksintegration, der producerer
telemetri fra applikationen.

**OpenTelemetry** er et sæt værktøjer og standarder til at instrumentere,
indsamle og eksportere telemetri. Det er ikke i sig selv en dashboard- eller
lagringstjeneste.

- Et **API** definerer de funktioner, som instrumenteringskode kan kalde.
- Et **SDK** implementerer indsamling og behandling af telemetri.
- En **exporter** sender eller eksponerer telemetrien til et andet system.

I .NET-konfigurationen bruges `AddOpenTelemetry()` til at sætte OpenTelemetry
op, og `WithMetrics()` til at konfigurere metrics. ASP.NET Core-instrumentering
kan indsamle telemetri om HTTP-requests håndteret af applikationen. Den præcise
konfiguration afhænger af de installerede OpenTelemetry-pakker.

En **Console exporter** skriver telemetri til konsollen, hvilket er nyttigt
under udvikling. En **Prometheus exporter** gør metrics tilgængelige for
Prometheus.

## Prometheus, scraping og tidsserier

**Prometheus** indsamler og gemmer metrics som tidsserier. En tidsserie er en
sekvens af måleværdier over tid, typisk knyttet til et navn og labels.

Prometheus bruger ofte **scraping** og en **pull-model**: Prometheus henter
målinger fra en applikation eller exporter med faste intervaller. Det adskiller
sig fra en push-model, hvor applikationen selv sender hver måling af sted.

**Prometheus Operator** hjælper med at administrere Prometheus-ressourcer og
konfiguration i Kubernetes. En **Helm-baseret opsætning** bruger Helm charts
til at installere og konfigurere monitoreringskomponenter i clusteret.

## NLog, Loki og Grafana

- **NLog** er et logging-bibliotek til .NET-applikationer.
- **Loki** gemmer og gør logs søgbare.
- **Grafana** viser dashboards og kan samle visualiseringer fra forskellige
  datakilder, for eksempel metrics fra Prometheus og logs fra Loki.

Kort sagt: NLog kan producere logs fra applikationen, Loki kan gemme dem, og
Grafana kan bruges til at undersøge og vise dem. Metrics, traces og logs kan
tilsammen give et mere komplet billede end én signaltype alene.

## Det kan du pege på i projektet

- **Metrics:** [api/Program.cs](../api/Program.cs) sætter OpenTelemetry op og eksponerer `/metrics`. [k8s/prometheus.yaml](../k8s/prometheus.yaml) viser, hvordan Prometheus finder og scraper API-pods.
- **Visualisering:** [k8s/grafana.yaml](../k8s/grafana.yaml) kobler Grafana til Prometheus. Loadtest-dashboardet ligger i [docs/Grafana_dashboards.json](../docs/Grafana_dashboards.json).
- **Afgrænsning:** Den nuværende opsætning demonstrerer metrics. Traces og NLog/Loki-logindsamling er ikke konfigureret, selv om begreberne er forklaret ovenfor.

## Perspektivering

- **Traces:** De er især nyttige, hvis et request senere går gennem flere services eller baggrundsarbejde, og man vil finde, hvor forsinkelsen opstår. Instrumentér da forløbet med OpenTelemetry og send traces til en backend, hvor de kan undersøges.
- **Logs:** Centraliserede, strukturerede logs er relevante, når fejl skal undersøges på tværs af flere API-replikaer. API'et kan skrive logs med request-id'er, sende dem til Loki og undersøge dem i Grafana.
- Start med de signaler, der hjælper med et konkret spørgsmål; for den nuværende enkelt-API-demo er metrics til loadtestens svartider og kapacitet det vigtigste.
