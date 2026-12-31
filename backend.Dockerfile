FROM golang:1.27 AS build

WORKDIR /
COPY go.mod go.sum ./

RUN go mod download

# Before the rest, so that a change in the code does not download them again.
COPY scripts/sounds/download.sh ./scripts/sounds/
# All of the same time, so that the layer they become is the same one in every
# image, and a server that has it does not download it again.
RUN scripts/sounds/download.sh /instruments/.sounds/instruments \
  && find /instruments -exec touch --date=@0 {} +

COPY . ./

# disable dependency on glibc
RUN CGO_ENABLED=0 go build -trimpath -ldflags="-s -w" -o /bin/score-backend .

FROM scratch
# The CA bundle the API checks Zitadel's certificate against: scratch has none.
# The build image's, from Debian's ca-certificates, so it is as new as that
# image, which Dependabot keeps up to date.
COPY --from=build /etc/ssl/certs/ca-certificates.crt /etc/ssl/certs/ca-certificates.crt
COPY db/migrations /db/migrations
COPY --from=build /instruments/ /
COPY --from=build /bin/score-backend /bin/score-backend
ENTRYPOINT ["/bin/score-backend"]
