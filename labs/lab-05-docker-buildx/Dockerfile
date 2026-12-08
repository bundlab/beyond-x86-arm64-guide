# syntax=docker/dockerfile:1

FROM --platform=$BUILDPLATFORM alpine:3.20 AS base
ARG TARGETPLATFORM
ARG TARGETARCH

RUN apk add --no-cache ca-certificates
WORKDIR /app
COPY entrypoint.sh /app/entrypoint.sh
RUN chmod +x /app/entrypoint.sh

ENV TARGET_PLATFORM=${TARGETPLATFORM}
ENTRYPOINT ["/app/entrypoint.sh"]
