# Performance- og loadtests

## Performance test og load test

En **performancetest** undersøger, hvordan et system opfører sig under en
bestemt arbejdsbelastning. Man kan blandt andet måle svartid, gennemløb
(requests pr. sekund), fejl og ressourceforbrug.

En **load test** er en performancetest, hvor systemet udsættes for en planlagt
belastning, der repræsenterer den trafik, man vil kunne håndtere. Testen bør
have et tydeligt succeskriterium, for eksempel en maksimal svartid ved en
bestemt request-rate.

En **SLA** (Service Level Agreement) er en aftale om serviceniveau, for eksempel
tilgængelighed eller svartider. Testens succeskriterier kan tage udgangspunkt i
sådanne krav, men en test alene er ikke en SLA.

## Testtyper og Pareto-princippet

- **Endurance test** kører en belastning over længere tid for at undersøge
  problemer, der først viser sig efter længere drift, for eksempel voksende
  ressourceforbrug.
- **Stress test** øger eller ændrer belastningen ud over det normale mål for at
  finde grænser og se, hvordan systemet fejler eller kommer sig.
- **Komponenttest** måler en enkelt komponent eller afhængighed isoleret fra
  resten af systemet.

Noterne nævner også **“most used”** og **“most visible”** tests. Det er ikke
entydige navne på standardiserede performancetesttyper: de kan beskrive, hvilke
brugerrejser man bør prioritere, fordi de bruges ofte eller er særligt synlige
for brugeren. Afklar den præcise betydning fra undervisningsmaterialet.

**80/20-reglen (Pareto)** er en tommelfingerregel om, at et mindretal af
årsager ofte står for en stor del af effekten. I testplanlægning kan den minde
os om at prioritere de få vigtigste brugerrejser eller flaskehalser først.
80/20 er ikke en garanti for, at et bestemt system følger præcis denne
fordeling.

## Trin i en performancetest

1. **Definér succeskriterier:** beslut hvilken belastning der skal kunne
   håndteres, og hvilke grænser der gælder for svartid og fejl.
2. **Fastlæg scenariet:** vælg requests, testdata, belastningsprofil og
   testvarighed.
3. **Klargør miljøet:** dokumentér konfiguration og ressourcer, og sørg for, at
   testværktøj og monitoreringsinfrastruktur er klar.
4. **Udfør testen:** kør det aftalte scenarie, og indsaml både
   applikationsmålinger og ressourceforbrug.
5. **Analysér resultatet:** sammenhold målingerne med succeskriterierne, og
   undersøg flaskehalse og fejl.
6. **Rapportér:** beskriv opsætning, resultat, begrænsninger og konklusion.
7. **Gentag ved behov:** gentag testen efter ændringer eller for at se, om
   resultatet kan reproduceres.

En sammenligning før og efter en ændring er kun meningsfuld, hvis de relevante
forhold er sammenlignelige, eller forskellene er tydeligt dokumenteret.

## Trin i en stress test

1. Definér formålet og den normale belastning, som resultatet skal sammenlignes
   med.
2. Vælg, hvad der skal øges eller ændres, for eksempel request-rate eller
   samtidige brugere.
3. Overvåg svartider, fejl, køer og ressourceforbrug, mens belastningen ændres.
4. Find punktet, hvor succeskriterier ikke længere overholdes, og observer
   hvordan systemet fejler eller genopretter sig.
5. Analysér flaskehalse og dokumentér fund, risici og begrænsninger.

Stress testens konkrete trin afhænger af systemet. Den bør udføres i et
kontrolleret testmiljø, ikke mod en tjeneste, hvor testen kan skade brugere
eller data.

## Headroom, change control og risikostyring

**Headroom** er den ekstra kapacitet, der er tilbage ud over den forventede
belastning. Headroom giver plads til udsving og vækst, men er ikke det samme som
en dokumenteret garanti for fremtidig kapacitet.

**Change control** er styring af ændringer: hvad der ændres, hvem der godkender
ændringen, hvornår den sker, og hvordan resultat eller rollback håndteres.

**Risikostyring** handler om at identificere mulige problemer, vurdere deres
sandsynlighed og konsekvens og beslutte, hvordan de skal håndteres. I
performancetestning kan risici for eksempel være urealistiske testdata, en
flaskehals i selve testmiljøet eller ændringer mellem to sammenlignede runs.

## Monitoreringsinfrastruktur

**Monitoreringsinfrastruktur** er de komponenter, der indsamler, transporterer,
gemmer og viser telemetri. Den kan selv påvirke testresultater, fordi den bruger
ressourcer. Dokumentér derfor, hvor monitoreringen kører, og om den deler
ressourcer med applikationen eller loadgeneratoren.

## Det kan du pege på i projektet

- **Testdesign og målinger:** [docs/metrics/test-description.md](../docs/metrics/test-description.md) beskriver scenarierne; [LoadTest-k6/script.js](../LoadTest-k6/script.js) genererer belastningen og måler svartid, fejl og gennemløb.
- **Resultater:** [docs/metrics/results.md](../docs/metrics/results.md) indeholder de faktiske kørsler. Scenario 7 viser, at samtidige køb ikke oversælger sektionerne.
- **Succeskriterium:** Testbeskrivelsens 200 ms er projektets eget SLO-mål, ikke en aftalt SLA.
- **Begrænsning:** Testene kører på én Minikube-node og deler maskine med k6. Resultaterne viser derfor ikke, hvordan systemet klarer sig på produktionshardware.

## Perspektivering

De dokumenterede kørsler er loadtests; de undersøger ikke langvarig drift eller hver komponent isoleret.

- **Endurance test:** Den er nyttig, hvis man vil opdage for eksempel hukommelseslækager eller gradvist faldende performance. Kør en stabil, realistisk belastning i længere tid, og følg ressourceforbrug og svartider undervejs.
- **Komponenttest:** Den er nyttig, hvis en end-to-end-test viser en flaskehals, men ikke dens årsag. Mål da API eller database isoleret med kontrollerede data; brug resultatet som supplement, ikke som bevis for hele systemets performance.
