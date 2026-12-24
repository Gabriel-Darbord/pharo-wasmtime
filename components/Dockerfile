# Builds the components of this folder. Each tool has one version, and each download a checksum.
# See scripts/build_components.sh.

FROM rust:1.96.0-slim-trixie@sha256:c37af730be4fd8104cbf9aedbd6ab259e51ca2d5437817a0f8680edf66ac6c28 AS build
ARG TARGETARCH
WORKDIR /work
RUN rustup target add wasm32-wasip2 wasm32-unknown-unknown \
 && apt-get update && apt-get install --yes --no-install-recommends curl ca-certificates

RUN set -e; \
    case "$TARGETARCH" in \
      arm64) cpu=aarch64; sdk=arm64; \
        sdkSum=9f80f1cf1a9fcbcd205a9ac1f0a73b3e979b1f21a91838969429a4fd6401c76d; \
        toolsSum=1646cc35fb7c740c466595608588ee82e98b09f46b3976c6c79340c942df5bda; \
        bindgenSum=dd4c6cf02a35036fc6b84a719b8cc9b0e3df5ea0b3db929f6c749ff7fc944fe8;; \
      amd64) cpu=x86_64; sdk=x86_64; \
        sdkSum=92848e3c1e3ba924d88489232ab916af7e7ff143ae9dd5f0e437ee0ba4e88d72; \
        toolsSum=cd8f0476b2cf39b5ea938b1617cfd26b288323049ba623db111b49da718fd4a1; \
        bindgenSum=89a947e25c2d5916e58c5d26a9e5c1e075844c5002644b1c37cf81be62a2558f;; \
    esac; \
    get() { \
      curl --fail --silent --show-error --location --output archive "https://github.com/$1"; \
      echo "$2  archive" | sha256sum --check --quiet; \
      mkdir -p "$3"; tar --extract --gzip --strip-components 1 --directory "$3" --file archive; rm archive; \
    }; \
    get "WebAssembly/wasi-sdk/releases/download/wasi-sdk-35/wasi-sdk-35.0-$sdk-linux.tar.gz" "$sdkSum" /opt/wasi-sdk; \
    get "bytecodealliance/wasm-tools/releases/download/v1.264.0/wasm-tools-1.264.0-$cpu-linux.tar.gz" "$toolsSum" /opt/tools; \
    get "bytecodealliance/wit-bindgen/releases/download/v0.64.1/wit-bindgen-0.64.1-$cpu-linux.tar.gz" "$bindgenSum" /opt/bindgen; \
    get "nayuki/QR-Code-generator/archive/refs/tags/v1.8.0.tar.gz" \
      2ec0a4d33d6f521c942eeaf473d42d5fe139abcfa57d2beffe10c5cf7d34ae60 /opt/qrcodegen

ENV PATH="/opt/tools:/opt/bindgen:$PATH" CARGO_TARGET_DIR=/target \
    RUSTFLAGS="--remap-path-prefix=/usr/local/cargo=cargo --remap-path-prefix=/work=components"
COPY markdown markdown
COPY printer printer
COPY probe probe
COPY qr-code qr-code
RUN mkdir /out \
 && cargo build --locked --release --target wasm32-unknown-unknown --manifest-path markdown/Cargo.toml \
 && wasm-tools component new /target/wasm32-unknown-unknown/release/markdown.wasm --output /out/markdown.wasm \
 && cargo build --locked --release --target wasm32-unknown-unknown --manifest-path printer/Cargo.toml \
 && wasm-tools component new /target/wasm32-unknown-unknown/release/printer.wasm --output /out/printer.wasm \
 && cargo build --locked --release --target wasm32-wasip2 --manifest-path probe/Cargo.toml \
 && cp /target/wasm32-wasip2/release/probe.wasm /out/probe.wasm
RUN wit-bindgen c --out-dir made qr-code/wit \
 && /opt/wasi-sdk/bin/clang --target=wasm32-wasip2 -mexec-model=reactor -Os -DNDEBUG -Wall -Wextra -Werror -s \
      -I made -I /opt/qrcodegen/c -o /out/qr-code.wasm \
      qr-code/qr-code.c made/qr_code.c made/qr_code_component_type.o /opt/qrcodegen/c/qrcodegen.c \
 && for each in /out/*.wasm; do wasm-tools validate "$each"; done

FROM scratch
COPY --from=build /out/ /
