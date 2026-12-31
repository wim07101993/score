package telemetry

import (
	"context"

	"go.opentelemetry.io/otel/trace"
	"go.opentelemetry.io/otel/trace/embedded"
)

// CurrentSpanTracerProvider has what is instrumented with it write to the span
// it runs in, instead of starting one of its own.
//
// It is for the generated API server. The span of a request is started before
// the API server gets it, so that the access log and the requests that match no
// operation are part of the trace. A second span would have every request be
// counted twice.
type CurrentSpanTracerProvider struct {
	embedded.TracerProvider
}

func (CurrentSpanTracerProvider) Tracer(string, ...trace.TracerOption) trace.Tracer {
	return currentSpanTracer{}
}

type currentSpanTracer struct {
	embedded.Tracer
}

// Start leaves the context as it is: what is started in it is a child of the
// current span itself. The name and the kind are those the span already has.
func (currentSpanTracer) Start(ctx context.Context, _ string, opts ...trace.SpanStartOption) (context.Context, trace.Span) {
	span := trace.SpanFromContext(ctx)
	config := trace.NewSpanStartConfig(opts...)
	span.SetAttributes(config.Attributes()...)
	return ctx, unendingSpan{span}
}

// unendingSpan leaves ending the span to whoever started it.
type unendingSpan struct {
	trace.Span
}

func (unendingSpan) End(...trace.SpanEndOption) {}
