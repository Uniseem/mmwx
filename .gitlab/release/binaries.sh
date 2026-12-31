set -eu
export RELEASE_TAG="${CI_COMMIT_TAG:-${RELEASE_TAG:-}}"
printf '%s\n' "$RELEASE_TAG" | grep -Eq '^[A-Za-z0-9][A-Za-z0-9_.-]{0,110}$' || exit 2
set -eo pipefail
apt-get update -qq
apt-get install -y --no-install-recommends curl xz-utils ca-certificates
(
  cd /tmp
  archive=node-v22.20.0-linux-x64.tar.xz
  curl -fsSLO https://nodejs.org/dist/v22.20.0/$archive
  curl -fsSLO https://nodejs.org/dist/v22.20.0/SHASUMS256.txt
  sha256sum --check --ignore-missing SHASUMS256.txt
  tar -xJf "$archive" -C /usr/local --strip-components=1
)
export VITE_SOURCE_REVISION="$CI_COMMIT_SHA"
(cd controller/web &&
npm ci --no-audit --no-fund
npm run build

)
(cd controller &&
go test ./internal/handler ./internal/license ./internal/mcp ./cmd/server
go build ./internal/storage

)
(cd agent &&
go test ./...
)
(cd xray-core &&
# Some upstream tests need live public resolvers or the separately
# cached geoip.dat. Run the deterministic protocol/core suite here;
# the release build below still compiles the entire paired runtime.
go test ./core ./app/dispatcher ./app/policy \
  ./common/crypto ./common/mux ./common/net ./common/protocol/... \
  ./proxy/anytls ./proxy/mieru ./proxy/socks ./proxy/vless/encoding \
  ./transport/internet/...
go build -o /tmp/mmwx-xray ./main

)
mkdir release-files
(cd controller && CGO_ENABLED=0 GOOS=linux GOARCH=amd64 go build -trimpath -ldflags "-s -w -X miaomiaowux/internal/version.Version=${RELEASE_TAG#v}" -o ../release-files/mmwx-controller-linux-amd64 ./cmd/server)
(cd controller && CGO_ENABLED=0 GOOS=linux GOARCH=arm64 go build -trimpath -ldflags "-s -w -X miaomiaowux/internal/version.Version=${RELEASE_TAG#v}" -o ../release-files/mmwx-controller-linux-arm64 ./cmd/server)
(cd controller && CGO_ENABLED=0 GOOS=windows GOARCH=amd64 go build -trimpath -ldflags "-s -w -X miaomiaowux/internal/version.Version=${RELEASE_TAG#v}" -o ../release-files/mmwx-controller-windows-amd64.exe ./cmd/server)
(cd agent && CGO_ENABLED=0 GOOS=linux GOARCH=amd64 go build -trimpath -ldflags "-s -w -X mmw-agent/internal/version.Version=${RELEASE_TAG#v}" -o ../release-files/mmwx-agent-linux-amd64 ./cmd/mmw-agent)
(cd agent && CGO_ENABLED=0 GOOS=linux GOARCH=arm64 go build -trimpath -ldflags "-s -w -X mmw-agent/internal/version.Version=${RELEASE_TAG#v}" -o ../release-files/mmwx-agent-linux-arm64 ./cmd/mmw-agent)
(cd xray-core && CGO_ENABLED=0 GOOS=linux GOARCH=amd64 go build -trimpath -ldflags "-s -w -X github.com/xtls/xray-core/core.MMWXVersion=${RELEASE_TAG#v}" -o ../release-files/mmwx-xray-linux-amd64 ./main)
(cd xray-core && CGO_ENABLED=0 GOOS=linux GOARCH=arm64 go build -trimpath -ldflags "-s -w -X github.com/xtls/xray-core/core.MMWXVersion=${RELEASE_TAG#v}" -o ../release-files/mmwx-xray-linux-arm64 ./main)
(cd xray-core && CGO_ENABLED=0 GOOS=windows GOARCH=amd64 go build -trimpath -ldflags "-s -w -X github.com/xtls/xray-core/core.MMWXVersion=${RELEASE_TAG#v}" -o ../release-files/mmwx-xray-windows-amd64.exe ./main)
test -n "$(find release-files -type f -size +0c -print -quit)"
