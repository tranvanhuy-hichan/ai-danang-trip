# Build Flutter web, rồi phục vụ bằng nginx.
# Image cirruslabs/flutter chậm cập nhật (stable = Dart 3.12) nên tự cài Flutter đúng phiên bản pubspec yêu cầu.
FROM debian:bookworm-slim AS build
ARG FLUTTER_VERSION=3.47.9
RUN apt-get update \
 && apt-get install -y --no-install-recommends git curl ca-certificates unzip xz-utils \
 && rm -rf /var/lib/apt/lists/*
RUN git clone --depth 1 --branch ${FLUTTER_VERSION} https://github.com/flutter/flutter.git /opt/flutter
ENV PATH="/opt/flutter/bin:${PATH}" FLUTTER_SUPPRESS_ANALYTICS=true CI=true
RUN git config --global --add safe.directory /opt/flutter \
 && flutter config --no-analytics --enable-web \
 && flutter precache --web
WORKDIR /src
COPY pubspec.yaml pubspec.lock ./
RUN flutter pub get
COPY . .
# Các giá trị này được nhúng vào bundle lúc build (công khai, không đặt bí mật).
ARG API_BASE_URL
ARG GOOGLE_WEB_CLIENT_ID=
RUN flutter build web --release \
    --dart-define=API_BASE_URL=${API_BASE_URL} \
    --dart-define=GOOGLE_WEB_CLIENT_ID=${GOOGLE_WEB_CLIENT_ID}

FROM nginx:1.27-alpine
COPY nginx.conf /etc/nginx/conf.d/default.conf
COPY --from=build /src/build/web /usr/share/nginx/html
EXPOSE 80
