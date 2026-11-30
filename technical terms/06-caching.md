# Caching

En **cache** gemmer data midlertidigt tættere på den kode, der skal bruge dem,
så gentagne opslag kan besvares hurtigere eller uden at belaste den primære
datakilde lige så meget. Cachedata er som regel en kopi; databasen eller en
anden kilde er fortsat autoriteten for dataene.

## Cache hit og cache miss

- **Cache hit:** forespørgslen finder de ønskede data i cachen og kan besvares
  derfra.
- **Cache miss:** dataene findes ikke i cachen, så applikationen henter dem fra
  den oprindelige kilde. Afhængigt af strategien kan resultatet derefter lægges
  i cachen.

## Skrivestrategier

En **skrivestrategi** beskriver, hvordan en ændring i data bliver skrevet til
datakilden og cachen.

- **Write-through:** applikationen skriver ændringen til den primære datakilde
  og opdaterer cachen som del af skriveforløbet. Det holder typisk cachen mere
  ajour, men skriveforløbet afhænger også af cacheopdateringen.
- **Write-back (write-behind):** ændringen skrives først til cachen og
  overføres til den primære datakilde senere. Det kan gøre skrivninger hurtige,
  men cachefejl eller nedbrud før overførslen kan betyde tabte ændringer.

De konkrete garantier afhænger af rækkefølge og implementering. En strategi skal
vælges ud fra, hvor gamle data må være, og hvor vigtigt det er ikke at miste en
skrivning.

## Eviction

En **eviction-strategi** bestemmer, hvilke data der fjernes, når cachen skal
frigøre plads. **Least Recently Used (LRU)** fjerner de data, der ikke har været
brugt i længst tid. Eviction er forskellig fra udløbstid (TTL): eviction sker
for at styre plads, mens TTL begrænser, hvor længe en cachepost må være gyldig.

## Cachetyper

- En **lokal cache** ligger i én applikationsinstans' hukommelse. Den er hurtig
  og enkel, men hver instans har sin egen kopi, som kan være forskellig eller
  blive mistet, når instansen genstarter.
- En **distribueret cache** ligger i en separat tjeneste, som flere
  applikationsinstanser kan dele. Den kan give fælles cachedata på tværs af
  replikaer, men tilføjer et netværkskald og en tjeneste, der også skal driftes.

Et **in-memory data store** opbevarer data i hukommelsen for hurtig adgang.
Redis er et eksempel, der ofte bruges som distribueret cache. In-memory
beskriver, hvor data primært tilgås; det garanterer ikke i sig selv, at data
aldrig persisteres eller kan gendannes.

## Redis i cloud og Kubernetes

Redis kan køres som en del af Kubernetes-infrastrukturen, eventuelt med en
**Redis Operator**, som automatiserer dele af installation og drift. En anden
mulighed er en **administreret Redis-tjeneste**, for eksempel AWS ElastiCache
eller en Redis-tjeneste i Azure. Tilgængelige produktnavne og funktioner kan
ændre sig, så kontrollér den aktuelle cloud-tjeneste, når der vælges løsning.

En operator eller en administreret tjeneste fjerner ikke behovet for at tage
stilling til tilgængelighed, backup, adgangskontrol, netværk, omkostninger og
fejlhåndtering.

I event booking-projektet bruges Redis som cache for sektioners tilgængelighed.
Cacheværdien er kun vejledende og har en kort TTL; databasen afgør stadig, om et
køb kan gennemføres.

## Det kan du pege på i projektet

- **Cache hit/miss og TTL:** [api/Program.cs](../api/Program.cs) læser tilgængelighed fra Redis, når den findes, og gemmer ellers databaseværdien med to sekunders TTL.
- **Skriveautoritet:** Købet i samme fil går altid til Postgres og kontrollerer pladser under en rækkelås. Redis kan derfor vise et forældet tal, men afgør ikke, om købet accepteres.
- **Delt cache:** [k8s/redis.yaml](../k8s/redis.yaml) viser Redis som en fælles Kubernetes-tjeneste, som API-replikaerne kan bruge.
- **Målt effekt:** [docs/metrics/results.md](../docs/metrics/results.md) sammenligner læsetest med og uden Redis. Resultaterne gælder den lokale testopsætning, ikke enhver belastning.

## Perspektivering

- **Skrivestrategier:** Projektet bruger ikke write-through eller write-back; Redis cacher kun læsninger, mens Postgres er autoriteten for køb. Hvis cachen senere skal indeholde ændrede forretningsdata, skal man først fastlægge konsistenskravene. Write-back vil være et dårligt valg for køb, fordi et cache-nedbrud kan miste en skrivning.
- **Lokal cache:** Den kan være relevant for data, der må være forskellige eller forældede på hver API-instans. Hvis alle replikaer skal se samme cacheværdi, som her, er en delt cache mere passende.
- **Redis-drift:** Hvis systemet bliver afhængigt af Redis i produktion, bør man vurdere backup, tilgængelighed og drift. En administreret tjeneste eller operator kan hjælpe, men skal vælges ud fra kravene; den nuværende demo har én Redis-instans.
