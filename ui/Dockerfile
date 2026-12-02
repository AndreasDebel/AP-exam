# Builds the booking UI into an image: nginx serving the Blazor files.
# Build from the repo root, for both Windows/Intel (amd64) and Apple Silicon Mac (arm64):
# docker buildx build --platform linux/amd64,linux/arm64 -t mortenj91/eventbooking-ui --push ui

# Step 1: compile the Blazor app into plain static files (html, js, wasm).
# $BUILDPLATFORM = the CPU of the machine running the build. The files this step makes are the same
# for every CPU, so the SDK runs natively instead of being emulated once per target platform.
FROM --platform=$BUILDPLATFORM mcr.microsoft.com/dotnet/sdk:10.0 AS build
WORKDIR /src
COPY . .
RUN dotnet publish EventBooking.Ui.csproj -c Release -o /publish

# Step 2: nginx serves those files. The browser downloads them and runs the app itself.
# This step is built once per --platform; nginx:1.27 exists for both amd64 and arm64.
FROM nginx:1.27
COPY --from=build /publish/wwwroot /usr/share/nginx/html
COPY nginx.conf /etc/nginx/conf.d/default.conf
