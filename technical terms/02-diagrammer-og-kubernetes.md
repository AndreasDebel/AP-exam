# Diagrammer og Kubernetes

## UML og C4

**UML** er en familie af diagramtyper med forskellige formål. Et UML
deployment-diagram viser typisk de fysiske eller virtuelle noder, hvor software
kører, de deployede artefakter og forbindelserne mellem dem.

**C4** er en model til at beskrive softwarearkitektur på flere abstraktionsniveauer:

1. **Context** – systemet og dets brugere eller eksterne systemer.
2. **Container** – de større deployerbare dele, for eksempel API og database.
3. **Component** – ansvar og dele inde i en container.
4. **Code** – detaljer i implementeringen, hvis det er nødvendigt.

C4-diagrammer besvarer derfor ikke alle det samme spørgsmål. Et C4
deployment-diagram viser, hvor C4-containere kører i et bestemt miljø. Et UML
deployment-diagram kan vise den samme slags fysiske udrulning med UML-notation.
De kan supplere hinanden: brug C4 til at forklare systemets struktur og UML
deployment til at vise noder, artefakter og forbindelser mere specifikt.

## Kubernetes

**Kubernetes** styrer containeriserede workloads i et cluster. Man beskriver
typisk den ønskede tilstand, og Kubernetes forsøger at bringe clusteret i
overensstemmelse med den.

### Workload, Deployment og ReplicaSet

En **workload** er en applikation eller opgave, som Kubernetes skal køre.
Kubernetes har forskellige workload-ressourcer til forskellige behov.

Et **Deployment** beskriver den ønskede tilstand for en stateless applikation,
for eksempel hvilket container-image der skal køre, og hvor mange replikaer der
ønskes. Deploymentet opretter og styrer et **ReplicaSet**.

Et **ReplicaSet** sørger for, at det ønskede antal ens pods findes. Hvis en pod
forsvinder, opretter det en erstatning. Når en Deployment opdateres, håndterer
den ReplicaSets for den gamle og nye version.

### Deklarativ konfiguration

**Deklarativt** betyder, at man beskriver den ønskede tilstand i stedet for at
skrive en trinvis instruktion om hver ændring. Kubernetes sammenligner den
beskrevne tilstand med den aktuelle og forsøger at rette forskellen.

### ConfigMap, miljøvariabler og monterede filer

En **ConfigMap** indeholder konfiguration, som ikke er hemmelig, adskilt fra
container-imaget. En applikation kan modtage værdier fra en ConfigMap som
miljøvariabler eller som filer monteret i en pod.

- **Miljøvariabler** er praktiske for enkelte værdier, som processen læser ved
  opstart.
- **Monterede filer (volumes)** gør konfiguration tilgængelig som filer i
  containerens filsystem.

Secrets er beregnet til følsomme værdier; en ConfigMap er ikke en erstatning for
hemmelighedshåndtering.

**Immutable** betyder, at en ressource eller konfigurationsværdi ikke kan
ændres efter oprettelsen. For eksempel kan en immutable ConfigMap hjælpe med
at sikre, at en pod bruger den konfiguration, den blev startet med. Det gælder
ikke automatisk alle Kubernetes-ressourcer.

### Volumes og persistens

Et **volume** gør lager tilgængeligt for en container i en pod. Et **ephemeral
volume** har en levetid knyttet til pod'en eller workloaden. Et **persistent
volume** er beregnet til at bevare data, selvom en pod bliver erstattet.

`emptyDir` er et almindeligt ephemeral volume: data overlever, at containeren
genstarter i samme pod, men slettes, når pod'en fjernes.

Et **PersistentVolume (PV)** er en lagerressource i clusteret. Et
**PersistentVolumeClaim (PVC)** er en anmodning fra en workload om lager med
bestemte egenskaber. Kubernetes kan forbinde PVC'en med et passende PV, ofte
via en StorageClass, der kan klargøre lager dynamisk.

Almindelige **adgangstilstande** beskriver, hvordan lageret kan monteres:

- **ReadWriteOnce (RWO):** read-write fra én node ad gangen. Det betyder ikke
  nødvendigvis, at kun én pod på noden må bruge volumen.
- **ReadWriteMany (RWX):** read-write fra flere noder på samme tid, hvis den
  underliggende lagring understøtter det.

Adgangstilstanden er ikke i sig selv en garanti for, at flere processer trygt
kan skrive til samme databasefiler. Det afhænger også af lagersystemet og
applikationen.

Et PV's **reclaim policy** beskriver, hvad der sker med selve lagerressourcen,
når dens PVC slettes. Typiske politikker er **Retain**, hvor lageret bevares,
og **Delete**, hvor det kan slettes sammen med den provisionerede ressource.
Den konkrete effekt afhænger af provisioneren.

### Stateful workloads og databaser i Kubernetes

En **stateful workload** skal bevare data eller identitet mellem genstarter.
En database er et typisk eksempel. En StatefulSet kan give pods stabile
identiteter og tilknyttede volumes, men den løser ikke automatisk backup,
replikering, failover eller databasekonsistens.

Det er muligt at køre databaser i Kubernetes, men det gør ikke driften
automatisk enklere. Man skal tage stilling til blandt andet:

- **Persistens:** hvor data ligger, og om de overlever pod- og nodefejl.
- **Performance:** om det underliggende lager kan levere den nødvendige
  svartid og gennemstrømning.
- **Sikkerhed:** adgang til databasen, credentials, netværk og beskyttelse af
  data.
- **Skalering:** om databasen skal have flere ressourcer, replikaer eller
  partitioneret data.
- **Kompleksitet:** ansvar for opgraderinger, backup, gendannelse og fejlscenarier.

Kubernetes styrer pods og volumes; det erstatter ikke databasens egne
mekanismer for transaktioner, backup og replikering.

### Helm

**Helm** er en pakkestyring til Kubernetes. Et Helm chart samler Kubernetes-
ressourcer og værdier, så en applikation kan installeres og opdateres som en
release.

Helm erstatter ikke Kubernetes; Helm hjælper med at beskrive og installere de
ressourcer, Kubernetes derefter kører.

## Det kan du pege på i projektet

- **Diagrammer:** [deployment-diagram-v3.drawio](../docs/visuals/deployment-diagram-v3.drawio) er den redigerbare deployment-tegning; [k8s-minikube-map-v2.svg](../docs/visuals/k8s-minikube-map-v2.svg) viser forbindelserne mellem Kubernetes-filerne.
- **Workloads og trafik:** [k8s/api.yaml](../k8s/api.yaml) viser API Deployment, replikaer, readiness probe og Service.
- **Persistens:** [k8s/postgres-a.yaml](../k8s/postgres-a.yaml) og [k8s/postgres-b.yaml](../k8s/postgres-b.yaml) viser StatefulSets og PVC'er. [k8s/schema.yaml](../k8s/schema.yaml) leverer databaseskemaet.
- **Afgrænsning:** Ressourcerne samles med Kustomize i [k8s/kustomization.yaml](../k8s/kustomization.yaml). Projektet bruger ikke Helm charts.

## Perspektivering

Helm kan være en fordel, hvis systemet skal installeres gentagne gange i flere miljøer med forskellig konfiguration. Man kunne samle Kubernetes-ressourcerne i et chart og bruge forskellige values-filer til for eksempel test og produktion. Til den nuværende Minikube-demo er Kustomize enklere og dækker behovet.
