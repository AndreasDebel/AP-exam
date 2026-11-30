# Drift, barrierer og rollback

## Operations og drift

**Operations** eller **drift** handler om at køre og vedligeholde systemet:
udrulning, konfiguration, overvågning, håndtering af fejl og ændringer over tid.
Arkitekturvalg bør derfor også vurderes ud fra, om systemet kan forstås og
betjenes, når det kører.

## Barrierebetingelser og kontrolpunkter

En **barrierebetingelse** er en på forhånd aftalt betingelse, der skal være
opfyldt, før en ændring må fortsætte. Den kan for eksempel være et sæt
acceptkriterier, beståede tests eller en aftalt grænse for fejlrate.

Et **kontrolpunkt** er et sted i udviklings- eller releaseforløbet, hvor nogen
vurderer, om betingelserne er opfyldt. Et **arkitektur-review** (ARB,
Architecture Review Board) kan være et sådant kontrolpunkt, hvis det indgår i
organisationens proces.

Kontrolpunkter gør det lettere at opdage problemer før en release, men bør
være knyttet til konkrete risici og beslutninger frem for at blive møder uden
et tydeligt formål.

## Rollback

**Rollback** betyder at vende tilbage til en tidligere version eller tilstand,
når en ændring giver problemer. **Rollback capabilities** er de tekniske og
operationelle muligheder, der gør det muligt at udføre dette.

Et **rollback-vindue** er den periode, hvor rollback stadig er praktisk og
sikker. Vindue og fremgangsmåde afhænger blandt andet af, om data eller
databaseskema er ændret på en måde, som den gamle version ikke kan håndtere.
En deployment kan derfor ikke vurderes isoleret fra datamigreringer.

En rollback-plan bør tydeliggøre, hvad der udløser rollback, hvem der beslutter
den, og hvilke trin der udføres.

## Design to Be Disabled

**Design to Be Disabled** betyder, at en funktion kan slås fra uden at skulle
fjerne eller genudrulle hele systemet. Det kan for eksempel ske med en
feature-toggle eller en kill switch.

I event booking-projektet er det konkrete eksempel en kill switch pr. sektion:
en sektion kan deaktiveres, mens andre sektioner fortsat kan bruges. Det er
ikke det samme som rollback: deaktivering slår en funktion fra, mens rollback
går tilbage til en tidligere version eller tilstand.

## Markdown-funktionalitet

Noterne indeholder både **“Markdown Functionality”** og
**“Markdown-funktionalitet”** i forbindelse med Design to Be Disabled og
rollback. Betydningen fremgår ikke af noterne alene. Det er derfor markeret som
uafklaret og bør afstemmes med undervisningsmaterialet, før udtrykket bruges i
præsentationen. Her betyder det ikke automatisk Markdown-formatet, som denne
fil er skrevet i.

## Det kan du pege på i projektet

- **Design to Be Disabled:** [api/Program.cs](../api/Program.cs) læser `disabled` under rækkelåsen ved køb. [k8s/README_killswitch.md](../k8s/README_killswitch.md) viser, hvordan man slår én sektion fra og tester, at de andre stadig virker.
- **Drift og kontrol:** [LoadTest-k6/README.md](../LoadTest-k6/README.md) beskriver, hvordan systemet startes og testes. [docs/metrics/test-description.md](../docs/metrics/test-description.md) fastlægger testscenarier og succeskriterier; de er testkriterier, ikke en formel release-godkendelse.
- **Kubernetes har rollback-mekanik:** En Deployment kan bevare tidligere ReplicaSets og rulles tilbage med `kubectl rollout undo`. Men [k8s/api.yaml](../k8s/api.yaml) bruger det foranderlige image-tag `latest`. Derfor kan en undo genskabe en gammel Deployment-revision uden nødvendigvis at hente den gamle kode. Projektet har ikke en pålidelig rollback af API-imaget sat op.
- **Uafklaret term:** “Markdown Functionality” har ingen fastlagt betydning i projektet; brug den ikke som en implementeret funktion.

## Perspektivering

- **Rollback:** Det bliver relevant, når en release kan påvirke rigtige køb eller data. Giv hvert API-image et unikt, uforanderligt tag (eller brug dets digest), og sæt Deployment til den præcise version. Så kan `kubectl rollout undo deployment/api -n booking` pege tilbage på den tidligere version. Aftal også, hvad der udløser rollback, og sørg for, at databaseændringer stadig kan bruges af den tidligere kode.
- **Barrierebetingelser:** Ved en mere risikofyldt release kan tests være en stopklods, før ændringen går videre, for eksempel at oversalgstesten består, og at readiness og fejlmålinger er acceptable. Det er mere end de nuværende loadtests, som måler systemets opførsel.
- **“Markdown Functionality”:** Betydningen skal først afklares med undervisningsmaterialet. Indtil da kan vi ikke meningsfuldt sige, hvornår eller hvordan princippet bør indføres.
