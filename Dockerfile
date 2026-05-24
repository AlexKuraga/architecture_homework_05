FROM ubuntu:24.04 AS build

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update && apt-get install -y --no-install-recommends \
    build-essential \
    cmake \
    libpoco-dev \
    libpq-dev \
    postgresql-client \
    libhiredis-dev \
    redis-tools \
    git \
    ca-certificates \
    && update-ca-certificates \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /app

RUN git clone https://github.com/sewenew/redis-plus-plus.git \
    && cd redis-plus-plus \
    && mkdir build \
    && cd build \
    && cmake .. \
    && make -j$(nproc) \
    && make install

COPY CMakeLists.txt .
COPY src ./src

RUN cmake -S . -B build -DCMAKE_BUILD_TYPE=Release \
    && cmake --build build -j$(nproc)

FROM ubuntu:24.04

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update && apt-get install -y --no-install-recommends \
    libpocofoundation80t64 \
    libpocoutil80t64 \
    libpoconet80t64 \
    libpocojson80t64 \
    libpocodata80t64 \
    libpocodatapostgresql80t64 \
    libpq5 \
    libhiredis1.1.0 \
    ca-certificates \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /app

COPY --from=build /app/build/file_storage_api /app/file_storage_api

COPY --from=build /usr/local/lib/libredis++* /usr/local/lib/

RUN ldconfig

EXPOSE 8080

ENV PORT=8080

CMD ["/app/file_storage_api"]