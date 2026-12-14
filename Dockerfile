FROM golang:1.23 as builder
RUN go install github.com/development-and-dinosaurs/paleoplay@v0.12.4

FROM ubuntu:noble
COPY --from=builder /go/bin/paleoplay /
RUN apt-get update && apt-get install -y ca-certificates tzdata rclone \
    && rm -rf /var/lib/apt/lists/*

COPY --chmod=0755 entrypoint.sh /entrypoint.sh

ENTRYPOINT ["/entrypoint.sh"]
