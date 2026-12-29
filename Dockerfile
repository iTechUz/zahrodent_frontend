
# syntax=docker/dockerfile:1

# ==================== BUILD ====================
FROM --platform=$BUILDPLATFORM node:20.20.2-alpine3.23 AS build

WORKDIR /app

COPY package.json package-lock.json ./

RUN --mount=type=cache,target=/root/.npm \
    npm install --legacy-peer-deps --no-audit --no-fund

COPY . .

ARG VITE_API_URL
ARG VITE_TELEGRAM_BOT_USERNAME
ARG VERSION=dev
ARG COMMIT=unknown

ENV VITE_API_URL=${VITE_API_URL}
ENV VITE_TELEGRAM_BOT_USERNAME=${VITE_TELEGRAM_BOT_USERNAME}

RUN npm run build

RUN printf '{"version":"%s","commit":"%s"}\n' \
    "$VERSION" "$COMMIT" > dist/version.json


# ==================== PRODUCTION ====================
FROM nginx:1.31.8-alpine3.24 AS runner

RUN apk upgrade --no-cache

COPY nginx.conf /etc/nginx/conf.d/default.conf

COPY --from=build /app/dist /usr/share/nginx/html

ARG VERSION=dev
ARG COMMIT=unknown

LABEL org.opencontainers.image.version=$VERSION \
      org.opencontainers.image.revision=$COMMIT

EXPOSE 80

HEALTHCHECK --interval=30s \
    --timeout=3s \
    --start-period=5s \
    --retries=3 \
    CMD wget -q -O /dev/null http://127.0.0.1/healthz || exit 1

CMD ["nginx", "-g", "daemon off;"]