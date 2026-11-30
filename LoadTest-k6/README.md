# Kør loadtesten

Trin for trin fra et tomt Minikube til en k6-kørsel. Hvad testene måler, og hvilke scenarier der findes, står i `docs/metrics/test-description.md`.

Kør alle kommandoer fra repo-roden i PowerShell. Flere af trinene skal blive ved med at køre, så du ender med 4-5 terminaler åbne.

## 1. Vælg setup til scenariet

yaml-filerne står som standard til demoen: 3 API-kopier, Redis til, 2 databaser. Hvert scenarie ændrer det her (se tabellen i `docs/metrics/test-description.md`). Ret filerne, før du starter systemet i trin 3.

| Hvad                | Hvor                                                                    | Ændring                                                                                                           |
|---------------------|-------------------------------------------------------------------------|-------------------------------------------------------------------------------------------------------------------|
| Antal API-kopier    | `k8s/api.yaml`                                                          | `replicas: 1` eller `3`                                                                                           |
| Redis til/fra       | `k8s/api.yaml`                                                          | `CacheEnabled` `"true"` eller `"false"`                                                                           |
| 1 eller 2 databaser | `k8s/db-credentials.yaml`                                               | For 1 database: ret `Host` i `b` til `postgres-a-0.postgres-a`                                                    |
| Antal places        | `k8s/schema.yaml`, `LoadTest-k6/run-mixed.sh`                           | 1.000.000 pr. sektion (101-140) fra `schema.yaml`. Scenario 10: 1000 pr. sektion, sat af `run-mixed.sh`           |
| Antal VUs           | `LoadTest-k6/script.js`                                                 | `preAllocatedVUs` / `maxVUs`: reads `20` / `1000`, writes `30` / `30`. `MODE=mixed` og `SPLIT=yes` har deres egne |
| CPU-grænse pr. pod  | `k8s/api.yaml`, `k8s/postgres-a.yaml`, `k8s/postgres-b.yaml` (`limits`) | `cpu: 250m` (en kvart kerne) i alle scenarier                                                                     |

VUs (k6's virtuelle brugere, én request ad gangen hver) ligger i k6-scriptet, så de kræver ikke noget af clusteret.

Skifter du setup, mens systemet kører, så send ændringerne til clusteret:
```
kubectl apply -k k8s
```

Skiftes kun `db-credentials.yaml`, genstarter API'en ikke af sig selv. Så kør også:
```
kubectl rollout restart deployment/api -n booking
```

Sæt yaml-filerne tilbage til demo-opsætningen, før I committer.

## 2. Start en frisk Minikube

Sørg for at DOCKER DESKTOP kører


```
minikube delete
```
```
minikube start --cpus=6 --memory=6000
```

- `--cpus=6` er hele clusterets størrelse. Hver pod har sin egen grænse i yaml-filerne (`resources` → `limits`), og de deler de 6 kerner. API og Postgres må højst bruge 0,25 kerne hver, så resten af laptoppens 4 fysiske kerner er til Windows og k6.
- `minikube delete` sletter også de gamle databaser. Det er meningen: så får de loadtest-sektionerne 101-140 fra `k8s/schema.yaml`.
- Siger den, at Docker Desktop har for lidt hukommelse eller CPU, så sæt tallet ned, eller giv Docker Desktop mere under Settings → Resources.

## 3. Start systemet

```
kubectl apply -k k8s
```
```
kubectl get pods -n booking -w
```

Vent, til alle pods viser `Running` og `1/1`. Stop visningen med Ctrl+C.

API-podsene crasher typisk et par gange (`Error`) i starten. API'en skal have Redis for at starte, og Redis er ikke klar endnu. Kubernetes genstarter dem selv. Hvis de bliver ved med at crashe, når Redis kører, så se fejlen med:
```
kubectl logs -n booking deployment/api --previous
```

## 4. Tjek, at Prometheus henter tal (ny terminal, lad den køre)

```
kubectl port-forward -n booking svc/prometheus 9090:9090
```

Gå til http://localhost:9090 → **Status → Target health**. Begge skal være **UP**:
- `api`: én linje pr. API-pod (svartider).
- `cadvisor`: én linje (CPU pr. pod).

## 5. Åbn Grafana (ny terminal, lad den køre)

```
kubectl port-forward -n booking svc/grafana 3000:3000
```

Gå til http://localhost:3000, log ind med `admin` / `admin` (tryk Skip ved nyt password). Vælg **Dashboards → New → Import**, og upload `docs/Grafana_dashboards.json`.

Graferne bruges til at forklare resultaterne. Tag screenshots under kørslerne og læg dem i `docs/metrics/images/`, for dataene forsvinder med clusteret.

## 6. Få en adresse til API'en (ny terminal, lad den køre)

```
minikube service api -n booking --url
```

Den skriver fx `http://127.0.0.1:61029`. Adressen virker kun, så længe terminalen er åben.

## 7. Kør k6 (ny terminal)

Én kørsel = 1 minuts warm-up ved første trins fart (måles ikke) + 30 s pause, og så alle trin: hvert trin er 1 minut ved fast fart, så 30 s pause, så næste trin med højere fart.

### Læsninger

8 trin, 50, 100, 150 ... 400 requests pr. sekund (1,5 min warm-up + 8 × 1,5 min = 13,5 minutter):
```
k6 run -e MODE=reads -e START=50 -e STEP=50 -e STEPS=8 -e BASE_URL=<adressen fra trin 6> LoadTest-k6/script.js
```

### Køb

Samme k6-kommando med `MODE=writes`.

Nulstil databasen før hver writes-kørsel med kommandoen herunder. Ved 2 databaser: kør den også med `postgres-b-0`.
```
kubectl exec -n booking postgres-a-0 -- psql -U postgres -d booking -c "UPDATE section SET sold=0 WHERE id BETWEEN 101 AND 140;" -c "VACUUM FULL section;"
```

- `UPDATE` sætter `sold` tilbage til 0.
- Hvert køb er en `UPDATE`, og Postgres gemmer den gamle version af rækken. Efter tusindvis af køb på de samme 40 rækker bliver tabellen langsommere. `VACUUM FULL` skriver tabellen på ny uden de gamle versioner.
- Alt andet kører videre: port-forwards, tunnel og Grafana.

### Fault isolation (Scenario 6)

Nulstil begge databaser, stop så database b, og kør med `SPLIT=yes`:
```
kubectl scale statefulset postgres-b -n booking --replicas=0
k6 run -e MODE=writes -e SPLIT=yes -e START=150 -e STEP=50 -e STEPS=8 -e BASE_URL=<adressen fra trin 6> LoadTest-k6/script.js
kubectl scale statefulset postgres-b -n booking --replicas=1
```

Med `SPLIT=yes` er hvert trin to scenarier med hver sin halve fart og 15 VUs: `rate_150_a` køber kun i database a, `rate_150_b` kun i b. Så kan køb, der hænger på den døde database, ikke bruge a's VUs op (`docs/metrics/test-description.md`, 6). Opsummeringen har derfor `{ scenario:rate_150_a }` og `{ scenario:rate_150_b }` i stedet for `db:a`/`db:b`-linjerne.

### Skriv resultaterne ind

k6's opsummering har en linje pr. trin, opkaldt efter farten, fx `{ scenario:rate_150 }`. Skriv for hvert trin ind i `docs/metrics/results.md`:
- `http_req_duration { scenario:rate_150 } ... p(95)=`: svartiden.
- `http_req_failed { scenario:rate_150 }`: fejlprocenten.

Er `dropped_iterations { scenario:rate_150 }` over 0, nåede k6 ikke at sende hele farten i det trin. Skriv det under Notes: det trin målte k6, ikke systemet.

Linjerne med `db:a` og `db:b` er de samme tal for hver database for sig. De bruges til fault isolation.

Rækkefølgen i opsummeringen er alfabetisk (`rate_100` før `rate_50`), ikke i trin-rækkefølge.

Lige over opsummeringen skriver k6 CPU pr. trin, hentet fra Prometheus, fx `rate_150: API 0.42  Postgres 0.18`. Det er den travleste API-pod og den travleste Postgres-pod i gennemsnit over trinnets minut (0.25 = podens grænse på en kvart kerne). Skriv dem i CPU-kolonnerne. Det kræver, at port-forwarden fra trin 4 stadig kører, ellers crasher k6 til sidst.

## 8. Nulstil mellem kørsler

Kun nødvendigt efter køb (`MODE=writes`), så gamle `sold`-tal ikke påvirker næste kørsel. Læsninger ændrer ikke data, så mellem to reads-kørsler kan du springe det over.

Mellem to writes-kørsler er nulstillingen i trin 7 nok. Den fulde nulstilling her bruges, når alt skal være helt frisk, fx før et nyt scenarie.

Tag dine Grafana-screenshots først: nulstillingen sletter også Prometheus' data og Grafanas dashboard.

```
kubectl delete -k k8s
```
```
minikube ssh -- sudo rm -rf /tmp/hostpath-provisioner/booking
```
Tjek, at det virkede: `booking` må ikke længere stå på listen.
```
minikube ssh -- ls /tmp/hostpath-provisioner
```

Kør derefter trin 3-6 igen: start systemet, start port-forwards og tunnel igen, importér dashboardet i Grafana igen, og brug den nye adresse fra trin 6 i k6-kommandoen.

- `delete -k` sletter pods og volumes, men Minikube beholder databasefilerne. `rm -rf` sletter dem, så `schema.yaml` kører igen og `sold` starter på 0.
- Port-forwards og tunnelen dør med pods'ene, derfor trin 4-6 igen.
