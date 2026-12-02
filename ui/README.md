Start UI'et lokalt (kræver at API'et kører på http://localhost:5133, se api/README.md):

```
dotnet run --project ui --launch-profile http
```

Åbn http://localhost:5286.

API'ets adresse står i `ui/wwwroot/appsettings.Development.json` (lokalt) og `ui/wwwroot/appsettings.json` (i clusteret: `/`, nginx sender videre til API'et, se `ui/nginx.conf`).

Byg og push imaget (hvis koden i ui/ ændres), kørt fra repo-roden. Det bygges til både Windows/Intel (`amd64`) og Mac med M-chip (`arm64`), og hver maskine henter selv den udgave, der passer til dens CPU:

```
docker buildx build --platform linux/amd64,linux/arm64 -t mortenj91/eventbooking-ui --push ui
```

Tjek at begge udgaver er på Docker Hub: `docker manifest inspect mortenj91/eventbooking-ui` skal vise både `amd64` og `arm64`.

Kør det på Minikube: se k8s/README.md.
