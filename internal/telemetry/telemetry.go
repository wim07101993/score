// Package telemetry sends what the server measures about itself to an
// OpenTelemetry collector.
package telemetry

import (
	"context"
	"errors"
	"fmt"
	"log/slog"
	"net/url"

	"go.opentelemetry.io/contrib/instrumentation/runtime"
	"go.opentelemetry.io/otel"
	"go.opentelemetry.io/otel/attribute"
	"go.opentelemetry.io/otel/exporters/otlp/otlpmetric/otlpmetrichttp"
	"go.opentelemetry.io/otel/exporters/otlp/otlptrace/otlptracehttp"
	"go.opentelemetry.io/otel/propagation"
	sdkmetric "go.opentelemetry.io/otel/sdk/metric"
	"go.opentelemetry.io/otel/sdk/resource"
	sdktrace "go.opentelemetry.io/otel/sdk/trace"
)

const defaultServiceName = "score-backend"

type Config struct {
	// OtlpEndpoint is the base url of the collector, which is sent OTLP over
	// http. Without one nothing is measured.
	OtlpEndpoint string
}

// Start has everything that is instrumented with OpenTelemetry send its traces
// and metrics to the collector, until the function it answers is called. That
// one sends what is still waiting to be sent.
//
// Everything but the endpoint is read by OpenTelemetry itself, from the
// environment variables it has for it, such as OTEL_SERVICE_NAME,
// OTEL_EXPORTER_OTLP_HEADERS and OTEL_TRACES_SAMPLER.
func Start(ctx context.Context, config Config) (shutdown func(context.Context) error, err error) {
	if config.OtlpEndpoint == "" {
		return func(context.Context) error { return nil }, nil
	}

	tracesUrl, err := url.JoinPath(config.OtlpEndpoint, "v1/traces")
	if err != nil {
		return nil, fmt.Errorf("failed to build the url to send traces to: %w", err)
	}
	metricsUrl, err := url.JoinPath(config.OtlpEndpoint, "v1/metrics")
	if err != nil {
		return nil, fmt.Errorf("failed to build the url to send metrics to: %w", err)
	}

	// Later ones win, so the environment can give the service another name.
	res, err := resource.New(ctx,
		resource.WithAttributes(attribute.String("service.name", defaultServiceName)),
		resource.WithTelemetrySDK(),
		resource.WithHost(),
		resource.WithFromEnv(),
	)
	if err != nil {
		return nil, fmt.Errorf("failed to describe this server: %w", err)
	}

	traceExporter, err := otlptracehttp.New(ctx, otlptracehttp.WithEndpointURL(tracesUrl))
	if err != nil {
		return nil, fmt.Errorf("failed to create the trace exporter: %w", err)
	}
	metricExporter, err := otlpmetrichttp.New(ctx, otlpmetrichttp.WithEndpointURL(metricsUrl))
	if err != nil {
		return nil, fmt.Errorf("failed to create the metric exporter: %w", errors.Join(err, traceExporter.Shutdown(ctx)))
	}

	tracerProvider := sdktrace.NewTracerProvider(
		sdktrace.WithResource(res),
		sdktrace.WithBatcher(traceExporter),
	)
	meterProvider := sdkmetric.NewMeterProvider(
		sdkmetric.WithResource(res),
		sdkmetric.WithReader(sdkmetric.NewPeriodicReader(metricExporter)),
	)
	shutdown = func(ctx context.Context) error {
		return errors.Join(tracerProvider.Shutdown(ctx), meterProvider.Shutdown(ctx))
	}

	if err := runtime.Start(runtime.WithMeterProvider(meterProvider)); err != nil {
		return nil, fmt.Errorf("failed to start measuring the go runtime: %w", errors.Join(err, shutdown(ctx)))
	}

	otel.SetErrorHandler(otel.ErrorHandlerFunc(func(err error) {
		slog.Warn("telemetry failed", slog.Any("err", err))
	}))
	// Baggage is left out: what a caller puts in it would be passed on to the
	// identity provider.
	otel.SetTextMapPropagator(propagation.TraceContext{})
	otel.SetTracerProvider(tracerProvider)
	otel.SetMeterProvider(meterProvider)

	return shutdown, nil
}
