package config

import (
	"encoding/json"
	"errors"
	"fmt"
	"net/url"
	"os"
	"score/internal/oidc"
	"score/internal/server"
	"score/internal/storage"
	"score/internal/telemetry"

	"github.com/kelseyhightower/envconfig"
)

type Config struct {
	HttpServerPort                 int    `envconfig:"HTTP_SERVER_PORT" json:"httpServerPort" default:"7001"`
	DbConnectionString             string `envconfig:"DB_CONNECTION_STRING" json:"dbConnectionString"`
	TokenIntrospectionUrl          string `envconfig:"TOKEN_INTROSPECTION_URL" json:"tokenIntrospectionUrl"`
	TokenIntrospectionClientId     string `envconfig:"TOKEN_INTROSPECTION_CLIENT_ID" json:"tokenIntrospectionClientId"`
	TokenIntrospectionClientSecret string `envconfig:"TOKEN_INTROSPECTION_CLIENT_SECRET" json:"tokenIntrospectionClientSecret"`
	UserInfoUrl                    string `envconfig:"USER_INFO_URL" json:"userInfoUrl"`
	// RolesKey is the user-info claim the roles are read from, or several of
	// them separated by commas, in which case a caller has the roles of all.
	RolesKey            string `envconfig:"ROLES_KEY" json:"rolesKey"`
	MaxRequestBodyBytes int64  `envconfig:"MAX_REQUEST_BODY_BYTES" json:"maxRequestBodyBytes" default:"33554432"`
	// SkipInterruptedRecalculation leaves a recalculation of the metadata that
	// was running when the server stopped interrupted, rather than running it
	// again from the start when the server starts.
	SkipInterruptedRecalculation bool `envconfig:"SKIP_INTERRUPTED_RECALCULATION" json:"skipInterruptedRecalculation"`
	// SoundsDirectory is the folder with the instruments playback plays with.
	// When it is not there the server has no sounds, and the apps cannot play a
	// score. The default is where scripts/sounds/download.sh puts them.
	SoundsDirectory string `envconfig:"SOUNDS_DIRECTORY" json:"soundsDirectory" default:".sounds/instruments"`
	// OtlpEndpoint is the base url of the OpenTelemetry collector traces and
	// metrics are sent to. Without one none are. It has the name OpenTelemetry
	// gives it, as the other settings of OpenTelemetry do, which are only read
	// from the environment.
	OtlpEndpoint string `envconfig:"OTEL_EXPORTER_OTLP_ENDPOINT" json:"otlpEndpoint"`
}

func FromFile(configPath string) (*Config, error) {
	f, err := os.Open(configPath)
	if err != nil {
		return nil, fmt.Errorf("failed to open config file: %w", err)
	}
	defer func(f *os.File) {
		err := f.Close()
		if err != nil {
			panic(err)
		}
	}(f)

	cfg := &Config{}
	decoder := json.NewDecoder(f)
	err = decoder.Decode(cfg)
	if err != nil {
		return nil, fmt.Errorf("failed to parse config file: %w", err)
	}
	return cfg, nil
}

func FromEnv() (*Config, error) {
	cfg := &Config{}
	err := envconfig.Process("", cfg)
	if err != nil {
		return nil, fmt.Errorf("failed to parse environment variables: %w", err)
	}
	return cfg, nil
}

func (cfg *Config) CopyFrom(other *Config) {
	if other.DbConnectionString != "" {
		cfg.DbConnectionString = other.DbConnectionString
	}
	if other.HttpServerPort != 0 {
		cfg.HttpServerPort = other.HttpServerPort
	}
	if other.TokenIntrospectionClientId != "" {
		cfg.TokenIntrospectionClientId = other.TokenIntrospectionClientId
	}
	if other.TokenIntrospectionClientSecret != "" {
		cfg.TokenIntrospectionClientSecret = other.TokenIntrospectionClientSecret
	}
	if other.TokenIntrospectionUrl != "" {
		cfg.TokenIntrospectionUrl = other.TokenIntrospectionUrl
	}
	if other.UserInfoUrl != "" {
		cfg.UserInfoUrl = other.UserInfoUrl
	}
	if other.RolesKey != "" {
		cfg.RolesKey = other.RolesKey
	}
	if other.MaxRequestBodyBytes != 0 {
		cfg.MaxRequestBodyBytes = other.MaxRequestBodyBytes
	}
	if other.SkipInterruptedRecalculation {
		cfg.SkipInterruptedRecalculation = true
	}
	if other.SoundsDirectory != "" {
		cfg.SoundsDirectory = other.SoundsDirectory
	}
	if other.OtlpEndpoint != "" {
		cfg.OtlpEndpoint = other.OtlpEndpoint
	}
}

func (cfg *Config) Validate() error {
	var errs []error

	if cfg.HttpServerPort < 80 {
		errs = append(errs, errors.New("cannot listen on a port lower than 80 for listening for http requests"))
	}

	if cfg.DbConnectionString == "" {
		errs = append(errs, errors.New("no database connection string specified in configuration"))
	}

	if cfg.TokenIntrospectionUrl == "" {
		errs = append(errs, errors.New("no token introspection endpoint specified in configuration"))
	} else if _, err := url.ParseRequestURI(cfg.TokenIntrospectionUrl); err != nil {
		errs = append(errs, fmt.Errorf("the given token introspection url is not a valid url: %w", err))
	}

	if cfg.TokenIntrospectionClientId == "" {
		errs = append(errs, errors.New("no client id to use as auth for token introspection"))
	}

	if cfg.TokenIntrospectionClientSecret == "" {
		errs = append(errs, errors.New("no client secret to use as auth for token introspection"))
	}

	if cfg.UserInfoUrl == "" {
		errs = append(errs, errors.New("no user info url"))
	} else if _, err := url.ParseRequestURI(cfg.UserInfoUrl); err != nil {
		errs = append(errs, errors.New("the given user info url is not a valid url"))
	}

	if cfg.RolesKey == "" {
		errs = append(errs, errors.New("no roles key"))
	}

	if cfg.MaxRequestBodyBytes <= 0 {
		errs = append(errs, errors.New("the maximum request body size must be a positive number of bytes"))
	}

	if cfg.SoundsDirectory == "" {
		errs = append(errs, errors.New("no sounds directory: leave the setting out for the default one"))
	}

	if cfg.OtlpEndpoint != "" {
		endpoint, err := url.Parse(cfg.OtlpEndpoint)
		if err != nil || endpoint.Host == "" || (endpoint.Scheme != "http" && endpoint.Scheme != "https") {
			errs = append(errs, errors.New("the given OTLP endpoint is not a valid http or https url"))
		}
	}

	if len(errs) > 0 {
		return errors.Join(errs...)
	}
	return nil
}

func (cfg *Config) Redacted() Config {
	return Config{
		HttpServerPort:                 cfg.HttpServerPort,
		DbConnectionString:             "********",
		TokenIntrospectionUrl:          cfg.TokenIntrospectionUrl,
		TokenIntrospectionClientId:     cfg.TokenIntrospectionClientId,
		TokenIntrospectionClientSecret: "********",
		UserInfoUrl:                    cfg.UserInfoUrl,
		RolesKey:                       cfg.RolesKey,
		MaxRequestBodyBytes:            cfg.MaxRequestBodyBytes,
		SkipInterruptedRecalculation:   cfg.SkipInterruptedRecalculation,
		SoundsDirectory:                cfg.SoundsDirectory,
		OtlpEndpoint:                   cfg.OtlpEndpoint,
	}
}

func (cfg *Config) ServerConfig() server.Config {
	return server.Config{
		Port:                cfg.HttpServerPort,
		MaxRequestBodyBytes: cfg.MaxRequestBodyBytes,
		SoundsDirectory:     cfg.SoundsDirectory,
	}
}

func (cfg *Config) TelemetryConfig() telemetry.Config {
	return telemetry.Config{
		OtlpEndpoint: cfg.OtlpEndpoint,
	}
}

func (cfg *Config) OidcClientConfig() oidc.ClientConfig {
	return oidc.ClientConfig{
		IntrospectionUrl: cfg.TokenIntrospectionUrl,
		UserInfoUrl:      cfg.UserInfoUrl,
		ClientId:         cfg.TokenIntrospectionClientId,
		ClientSecret:     cfg.TokenIntrospectionClientSecret,
		RolesKey:         cfg.RolesKey,
	}
}

func (cfg *Config) DatabaseConfig() storage.DatabaseConfig {
	return storage.DatabaseConfig{
		ConnectionString: cfg.DbConnectionString,
	}
}
