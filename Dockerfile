FROM debian:bookworm-slim AS builder
RUN apt-get update && apt-get install -y --no-install-recommends \
    bash build-essential ca-certificates coreutils curl file git procps python3 time \
    tmux unzip util-linux xz-utils zip && rm -rf /var/lib/apt/lists/*
ENV PATH="/root/.cargo/bin:${PATH}"
WORKDIR /workspace/rattle-todo
COPY scripts/ scripts/
COPY .bazelversion Makefile ./
RUN make setup
RUN make bootstrap
COPY . .
RUN make build

FROM debian:bookworm-slim
COPY --from=builder /workspace/rattle-todo/todo /usr/local/bin/todo
WORKDIR /data
ENV TODO_FILE=/data/tasks.tsv
ENTRYPOINT ["/usr/local/bin/todo"]
CMD ["list"]
