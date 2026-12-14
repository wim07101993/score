FROM golang:1.27 AS build

WORKDIR /
COPY go.mod go.sum ./

RUN go mod download

COPY . ./

# disable dependency on glibc
RUN CGO_ENABLED=0 go build -trimpath -ldflags="-s -w" -o /bin/score-backend .

FROM scratch
# The CA bundle the API checks Zitadel's certificate against: scratch has none.
# The build image's, from Debian's ca-certificates, so it is as new as that
# image, which Dependabot keeps up to date.
COPY --from=build /etc/ssl/certs/ca-certificates.crt /etc/ssl/certs/ca-certificates.crt
COPY db/migrations /db/migrations
COPY --from=build /bin/score-backend /bin/score-backend
ENTRYPOINT ["/bin/score-backend"]
