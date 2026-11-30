# Fejlkilder

Problemer vi stødte på, mens vi satte belastningstestene op, og hvad vi gør ved hvert af dem. Hvert af dem kan få p95 eller fejlraten til at måle testopsætningen i stedet for systemet. Kørsler med bogstaver ligger i `other-results/`: A-J i `sc1-other-results.md`, K-Y i `sc2-other-results.md` ("R" betyder her altid R i `sc2-other-results.md`, ikke R1 i sc5 eller sc8). Kørsler med tal ("Scenario 3", "writes-kørsel 1") ligger i `results.md`. Det design, de førte til, står i `test-description.md`.

| #   | Fejlkilde                                  | Hvad vi gør nu                                         | Status                       |
|-----|--------------------------------------------|--------------------------------------------------------|------------------------------|
| 1   | k6 starter VUs under et trin               | Reads: start med 20 VUs, op til 1000                   | Accepteret, stadig til stede |
| 2   | For mange VUs startet på én gang           | Ingen pre-allokering af 1500 VUs                       | Undgået                      |
| 3   | CPU-grænse for høj til at finde en grænse  | 0,25 kerne pr. API-kopi og pr. Postgres                | Rettet                       |
| 4   | Gamle data i databasen (writes)            | Nulstil `sold` og `VACUUM FULL` før hver writes-kørsel | Mistænkt, afkræftet          |
| 5   | Et koldt system i første trin              | 1 umålt minuts opvarmning før første trin              | Rettet                       |
| 6   | For mange requests i gang på én gang       | Writes: `maxVUs` = API'ens connection pool (30)        | Brugt i alle writes-kørsler  |
| 7   | To stabile tilstande nær grænsen           | Læs dropped iterations ved siden af p95                | Støj vi må forvente          |
| 8   | Tunnelen afviser eller lukker forbindelser | Færre VUs = færre forbindelser                         | Set med mange VUs, ikke løst |
| 9   | Prometheus-CPU over korte vinduer          | Gennemsnit af CPU over mindst 45 s                     | Set i C og Q-X               |
| 10  | API'ens connection pool-størrelse          | 30 pr. API-kopi pr. database, ens i alle rækker        | Accepteret, stadig til stede |

## 1. k6 starter VUs under et trin

En VU (virtuel bruger: én k6-arbejder, der sender requests) kan kun sende én request ad gangen. Når requests bliver langsomme, skal k6 bruge flere VUs for at holde raten. Den starter dem under trinnet, og mens en ny VU starter, bliver de requests, den skulle have sendt, sprunget over og talt som `dropped_iterations`.

- **Set i:** næsten alle reads-kørsler. D: k6 startede 209 VUs, `vus_max` voksede til 1000, og k6 droppede 123-552 iterations pr. trin. P1-P3 (writes, 1000 VUs): op til 816 droppet pr. trin.
- **Virkning:** systemet får lidt mindre belastning end trinnets rate, og det koster CPU at starte VUs på den samme maskine som clusteret.
- **Hvad vi gør:** til reads starter vi 20 VUs og tillader op til 1000, og vi skriver de droppede iterations pr. trin i noterne for hver kørsel. Writes bruger faste 30 VUs (se 6); dér betyder droppede iterations, at systemet er for langsomt, ikke k6.

## 2. For mange VUs startet på én gang

At starte alle VUs fra begyndelsen ligner løsningen på 1, men det var værre.

- **Set i:** H. Med `preAllocatedVUs: 1500` fejlede omkring 27 % af alle requests fra første sekund, i hvert trin i alle 3 kørsler. Alle fejl var på Minikube-tunnelens lokale port (`actively refused`, `forcibly closed`): tunnelen kunne ikke tage 1500 forbindelser på én gang.
- **Virkning:** fejlraten målte tunnelen, ikke API'en. p95 for de vellykkede requests var kun omkring 45 ms.
- **Hvad vi gør:** gik tilbage til 20 / 1000 (se 1).

## 3. CPU-grænse for høj til at finde systemets grænse

Testen leder efter den rate, hvor p95 går over 200 ms. Hvis pods får for meget CPU, ligger den rate højere, end én maskine med k6 kan sende.

- **Set i:** A-C. Med 1 kerne hver nåede ingen pod sin grænse, selv ved 2200 req/s.
- **Virkning:** grænsen kan ikke findes, eller den grænse, man finder, er k6's eller tunnelens.
- **Hvad vi gør:** 0,25 kerne pr. API-kopi og pr. Postgres (fra D og frem). Grænsen for reads er nu omkring 1750 req/s, og X- og Z-skalering tilføjer rigtige kerner i stedet for at dele de samme.

## 4. Gamle data i databasen (writes)

Hver booking kører en `UPDATE` på en sektions `sold`-kolonne. Postgres gemmer den gamle kopi af rækken (en død rækkeversion), indtil vacuum rydder op, så vi mistænkte, at kørslerne blev langsommere, efterhånden som de hobede sig op.

- **Set i:** N1 og N2 var langsommere end M, uden nulstilling imellem.
- **Afkræftet af:** O (M gentaget på friske databaser) var lige så langsom som N1 og N2. P1-P3, også nulstillet før hver kørsel, zigzaggede stadig. M var undtagelsen.
- **Hvad vi gør:** nulstiller stadig før hver writes-kørsel (`UPDATE ... sold=0` + `VACUUM FULL`, README trin 6), så alle kørsler starter fra samme tilstand. Det er dog ikke årsagen til de langsomme writes.

## 5. Et koldt system i første trin

Nystartede pods er langsomme i begyndelsen: .NET oversætter kode første gang, den bruges (JIT), og API'en åbner nye databaseforbindelser.

- **Set i:** D, anvendt et par minutter før kørslen; dens langsomste enkelte request (1,68 s) var i første trin.
- **Virkning:** første trins p95 bliver pustet op, så grænsen kan se lavere ud, end den er.
- **Hvad vi gør:** 1 umålt minut ved første trins rate, derefter 30 s pause, før første målte trin (i `script.js` fra E og frem).

## 6. For mange requests i gang på én gang

Med `maxVUs: 1000` bliver k6 ved med at starte VUs, når requests bliver langsomme, så et kort langsomt øjeblik bliver til hundredvis af requests, der venter inde i API'en på en af dens 30 databaseforbindelser. Hvert køb holder en rækkelås på en af kun 40 rækker; når API'en mangler CPU, står transaktioner `idle in transaction` med låsen holdt, og de andre står i kø bag dem. Ophobningen gør hver request dyrere, så langsomheden forstærker sig selv, indtil en pause lader den løbe af. Det var det, der fik writes-trinnene til at zigzagge (tegning: `other-images/metastable-failure.svg`).

- **Set i:** Q (samme rate i hvert trin, stadig langsom/hurtig/langsom/hurtig), R (koldstart direkte på 300) og S (spring fra 150 til 300), som begge kollapsede i 30-40 s og derefter kørte stabilt ved 300.
- **Virkning:** p95 på 1-3 s og fejl (`pool has been exhausted`) ved en rate, systemet godt kan bære; om et trin lander i den langsomme eller den hurtige tilstand, ligner tilfældighed.
- **Hvad vi gør:** i alle writes-kørsler: `preAllocatedVUs` = `maxVUs` = 30, størrelsen på API'ens connection pool. Ventetiden sker så i k6 og tælles som `dropped_iterations` i stedet for at hobe sig op inde i systemet (V, X). Trappen i X steg jævnt uden zigzag. 100 VUs (T, U) hjalp mindre.
- **Pris:** over grænsen kan p95 ikke længere stige ret meget (højst 30 requests venter på én gang), så overbelastningen viser sig som droppede iterations og en lavere opnået rate, ikke som p95.

## 7. To stabile tilstande nær grænsen

Tæt på grænsen kan den samme rate køre i en hurtig tilstand (p50 5 ms) eller en langsom (p50 90 ms), og systemet kan skifte mellem dem midt i et trin, uden at noget i testen ændrer sig.

- **Set i:** V (trin 1 hurtigt, derefter langsomt fra 10 s inde i trin 2 resten af kørslen), U (langsom hele vejen).
- **Udelukket som udløser:** døde rækkeversioner (tabellen er 136 kB, opdateringerne er HOT) og ventetid på disken ved commit (W, `synchronous_commit = off`, var ikke bedre). Et Postgres-checkpoint kørte 6 s før V skiftede, men Q's langsomme perioder passede ikke med checkpointene.
- **Hvad vi gør:** forventer støj omkring selve grænsen. Et trin tæller som over grænsen, når p95 er over 200 ms *eller* en tydelig andel af iterations er droppet.

## 8. Tunnelen afviser eller lukker forbindelser

`minikube service --url` bærer al k6's trafik. Den fejler på to måder, begge kun med mange VUs:

- **Korte byger af `connection refused`** på tunnelens port, når k6 starter mange VUs ved opvarmningen eller starten af et trin. Set i E, G og J1 (opvarmning), J2 og I3 (start af trin 1750; I3 er også Scenario 1 kørsel 3), og i Scenario 3, 5, 9 og 10 (reads med op til 1000 VUs, højst 0,33 % pr. trin). `EOF` (tunnel) i K, M og O.
- **Mange forbindelser lukket:** efter nogle minutter med op til 1000 forbindelser begyndte tunnelen at lukke omkring 30 % af dem (`wsarecv: An existing connection was forcibly closed by the remote host`), mens API'en selv svarede normalt. Set i S (fra omkring 3 minutter inde), H (1500 VUs, se 2) og R1 i `sc5-other-results.md` (3000 VUs: 40,70 % fejlede, langt de fleste `connection refused`).
- **Virkning:** fejlraten måler tunnelen, ikke systemet.
- **Hvad vi gør:** holder antallet af VUs nede (se 6). Med 30 VUs er der ikke set tunnelfejl i nogen writes-kørsel (V-Y og Scenario 2, 4, 6, 7, 8 og købene i 10). Reads-kørslerne (op til 1000 VUs) viser stadig de korte byger; de holder sig under 1 % og ændrer ikke nogen grænse.

## 9. Prometheus-CPU over korte vinduer

cAdvisor opdaterer sine CPU-tællere kun hvert 10.-15. sekund, så `rate(...[20s])` har ofte for få målinger og viser huller eller 0.

- **Set i:** Q-X (CPU-rater over 20 s blev hullede), C (huller i Grafanas CPU-panel med `[30s]`-vindue).
- **Hvad vi gør:** `script.js` tager allerede gennemsnittet over hvert trins hele minut (`[1m]`). Til finere detaljer: brug et vindue på mindst 45 s.

## 10. API'ens connection pool-størrelse

Hver API-kopi åbner højst 30 forbindelser pr. database (`Maximum Pool Size=30` i `k8s/db-credentials.yaml`). 30 blev valgt til rækkerne med 3 API'er: 3 kopier × 30 = 90 holder sig under Postgres' standardgrænse på 100 forbindelser. Den holdes på 30 i alle rækker, også med 1 API, så rækkerne kun adskiller sig i det, de tester.

- **Set i:** K (3.280 `pool has been exhausted`; fejlteksten nævner Max Pool Size 30 og Timeout 3 s), M og O, og R (alle 30 forbindelser optaget i `pg_stat_activity`; requests ud over dem ventede op til 3 s og fejlede så).
- **Virkning:** højst 30 køb pr. API-kopi taler med en database på én gang; resten venter inde i API'en (se 6) i op til 3 s (`Timeout=3`, egentlig sat for fejlisolering (#12), så forbindelser til en død database fejler hurtigt). Writes-VUs (30) hænger sammen med dette tal, så i rækker med flere API-kopier eller databaser kan de 30 VUs, ikke systemet, blive grænsen.
- **Målt med flere VUs:** R3 i `other-results/sc8-other-results.md` kørte Scenario 8 med 180 VUs (3 API-kopier × 2 databaser × 30 forbindelser) i stedet for 30. Det gav ikke mere gennemløb: højst 527 req/s mod 799 med 30 VUs, p95 over 1 s i alle trin og Postgres på sin grænse (0,24-0,25 kerne) fra første trin. De 30 VUs skjulte altså ikke kapacitet i Scenario 8. Sandsynlig årsag (ikke målt): flere køb, der venter på låse på de samme 40 rækker.
- **Kan undersøges videre på to måder:**
  - Tæl ventende køb: tag `pg_stat_activity` (Postgres' liste over åbne forbindelser) flere gange under et trin og tæl rækker med `wait_event_type = 'Lock'`, med 180 VUs og med 30. Mange flere ventende med 180 peger på låse.
  - Spred købene: kør R3 igen med køb fordelt på langt flere sektioner, fx 400. Stiger gennemløbet ved samme CPU-grænse, var låsene årsagen. Mere CPU til Postgres kan ikke skille de to forklaringer ad: den hjælper både ved CPU-mangel og ved låse, fordi hvert køb holder sin lås kortere.
- **Ikke målt:** om en anden pool-størrelse ændrer writes-grænsen.
- **Hvad vi gør:** beholder 30 overalt. Et rigtigt system ville sætte en grænse for samtidige requests foran poolen (load shedding: ekstra requests får et hurtigt 503 i stedet for at vente), se `other-images/metastable-failure.svg`.
