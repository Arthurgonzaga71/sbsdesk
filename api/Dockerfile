FROM rust:1.85-alpine AS build
RUN apk add --no-cache musl-dev
WORKDIR /work
COPY Cargo.toml ./
COPY src ./src
RUN cargo build --release
FROM alpine:3.20
RUN adduser -D -u 10001 sbs
COPY --from=build /work/target/release/sbsdesk-api /usr/local/bin/sbsdesk-api
USER sbs
EXPOSE 8080
CMD ["sbsdesk-api"]
