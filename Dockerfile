FROM debian:bookworm-slim
RUN apt-get update && apt-get install -y --no-install-recommends \
    bash build-essential ca-certificates coreutils curl file git python3 unzip xz-utils zip \
    && rm -rf /var/lib/apt/lists/*
ENV PATH="/root/.cargo/bin:${PATH}"
WORKDIR /workspace/rattle-todo
COPY scripts/ scripts/
COPY .bazelversion Makefile ./
RUN make setup
RUN make bootstrap
COPY . .
RUN make build
ENTRYPOINT ["./todo"]
CMD ["list"]
