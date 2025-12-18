# Dockerfile
FROM ubuntu:22.04 AS builder

# Устанавливаем переменные окружения для избежания интерактивных вопросов
ENV DEBIAN_FRONTEND=noninteractive

# Устанавливаем зависимости для сборки
RUN apt-get update && apt-get install -y \
    build-essential \
    cmake \
    git \
    wget \
    software-properties-common \
    libgl1-mesa-dev \
    libglu1-mesa-dev \
    libpq-dev \
    postgresql-client \
    qt6-base-dev \
    qt6-tools-dev \
    qt6-tools-dev-tools \
    qt6-charts-dev \
    libqt6sql6-psql \
    pkg-config \
    && rm -rf /var/lib/apt/lists/*

# Создаем рабочую директорию
WORKDIR /app

# Копируем исходный код
COPY . .

# Создаем директорию build и компилируем проект
RUN mkdir -p build && cd build && \
    cmake .. && \
    make -j$(nproc)

# Создаем финальный образ
FROM ubuntu:22.04

# Устанавливаем runtime зависимости
RUN apt-get update && apt-get install -y \
    libgl1-mesa-glx \
    libglu1-mesa \
    libpq5 \
    libqt6core6 \
    libqt6widgets6 \
    libqt6sql6 \
    libqt6network6 \
    libqt6charts6 \
    libqt6sql6-psql \
    qt6-base-dev-tools \
    ca-certificates \
    && rm -rf /var/lib/apt/lists/*

# Создаем пользователя для запуска приложения
RUN useradd -m -u 1000 appuser

WORKDIR /app

# Копируем скомпилированное приложение и ресурсы
COPY --from=builder /app/build/WebGraphApp /app/WebGraphApp
COPY --from=builder /app/index.html /app/index.html
COPY --from=builder /app/WebGraphApp.ui /app/WebGraphApp.ui
COPY --from=builder /app/*.cpp /app/*.h /app/

# Копируем необходимые библиотеки Qt
RUN ldd /app/WebGraphApp | grep "=> /" | awk '{print $3}' | xargs -I '{}' cp --parents '{}' /app/ || true

# Устанавливаем права
RUN chown -R appuser:appuser /app
USER appuser

# Экспонируем порт для веб-сервера
EXPOSE 8080

# Команда запуска
CMD ["/app/WebGraphApp"]
