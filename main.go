package main

import (
	"context"
	"errors"
	"flag"
	"fmt"
	"log"
	"log/slog"
	"net/http"
	"os"
	"score/config"
	"score/internal/bootstrap"
	"score/internal/oidc"
	"score/internal/server"
	"score/internal/storage"

	"github.com/golang-migrate/migrate/v4"
	_ "github.com/golang-migrate/migrate/v4/source/file"
	slogctx "github.com/veqryn/slog-context"
)

// The API is described in api/openapi-spec.yaml; the server that serves it is
// generated from that document into internal/api.
//go:generate go tool ogen --config ogen.yml --target internal/api --package api --clean api/openapi-spec.yaml

var cfg = &config.Config{}
var dc *bootstrap.DependencyContainer

var configPath string
var skipInterruptedRecalculation bool

func main() {
	ctx := context.Background()
	slog.SetDefault(slog.New(slog.NewJSONHandler(os.Stdout, &slog.HandlerOptions{Level: slog.LevelDebug})))

	flag.StringVar(&configPath, "config", "", "Specifies the file from which config should be read. If none is provided, only environment variables are read.")
	flag.BoolVar(&skipInterruptedRecalculation, "skip-interrupted-recalculation", false, "Leaves a recalculation of the metadata that was running when the server stopped interrupted, rather than running it again from the start. Can also be set as SKIP_INTERRUPTED_RECALCULATION or skipInterruptedRecalculation in the config file.")
	flag.Parse()

	fromEnv, err := config.FromEnv()
	if err != nil {
		log.Fatalf("failed to read config from env: %v", err)
	}
	slog.Debug("env config", slog.Any("config", fromEnv.Redacted()))
	cfg.CopyFrom(fromEnv)

	if configPath != "" {
		fromFile, err := config.FromFile(configPath)
		if err != nil {
			log.Fatalf("failed to get config from file: %v", err)
		}
		slog.Debug("file config", slog.Any("config", fromFile.Redacted()))
		cfg.CopyFrom(fromFile)
	}

	if skipInterruptedRecalculation {
		cfg.SkipInterruptedRecalculation = true
	}

	slog.Info("validating config")
	if err := cfg.Validate(); err != nil {
		log.Fatalf("config invalid: %v", err)
	}

	dc = bootstrap.DefaultDependencyContainer(
		bootstrap.NewSingleton[oidc.ClientConfig](cfg.OidcClientConfig()),
		bootstrap.NewSingleton[storage.DatabaseConfig](cfg.DatabaseConfig()),
		bootstrap.NewSingleton[server.Config](cfg.ServerConfig()),
	)

	logger, err := dc.Logger.Provide(ctx)
	if err != nil {
		log.Fatalf("failed to create default logger: %v", err)
	}

	slog.SetDefault(logger)
	slog.Info("starting application with config", slog.Any("config", cfg.Redacted()))

	if err := runMigrations(ctx); err != nil {
		slog.Error("failed to run migrations", slogctx.Err(err))
		os.Exit(1)
	}
	if err := runRecalculations(ctx); err != nil {
		slog.Error("failed to start running recalculations", slogctx.Err(err))
		os.Exit(1)
	}
	if err := serveHttp(ctx); err != nil {
		slog.Error("failed to run http server", slogctx.Err(err))
		os.Exit(1)
	}
}

func runMigrations(ctx context.Context) (err error) {
	slogctx.Info(ctx, "running migrations")

	var m *bootstrap.DependencyWithCleanup[*migrate.Migrate]
	m, err = dc.Migrate.Provide(ctx)
	if err != nil {
		return fmt.Errorf("failed to start database migration: %w", err)
	}
	defer func() {
		err = errors.Join(err, m.Cleanup())
	}()

	if err = m.Dependency.Up(); err != nil {
		if errors.Is(err, migrate.ErrNoChange) {
			slogctx.Info(ctx, "migrations already up-to-date")
			return nil
		}
		return fmt.Errorf("failed to run migrations: %w", err)
	}

	slogctx.Info(ctx, "migrated successfully")
	return err
}

// runRecalculations starts running the recalculations of the metadata in the
// background, for as long as the process lives: the one that was running when
// the server stopped first, then the ones that are asked for.
func runRecalculations(ctx context.Context) error {
	recalculator, err := dc.Recalculator.Provide(ctx)
	if err != nil {
		return fmt.Errorf("failed to create the recalculator: %w", err)
	}
	go recalculator.Run(ctx, !cfg.SkipInterruptedRecalculation)
	return nil
}

func serveHttp(ctx context.Context) (err error) {
	slogctx.Info(ctx, "starting http server")

	var httpServer *http.Server
	httpServer, err = dc.HttpServer.Provide(ctx)
	if err != nil {
		return fmt.Errorf("failed to create http server: %w", err)
	}

	slogctx.Info(ctx, "start listening for http requests", slog.String("addr", httpServer.Addr))

	err = httpServer.ListenAndServe()
	if err != nil {
		return fmt.Errorf("failed to listen for requests: %w", err)
	}
	return nil
}
