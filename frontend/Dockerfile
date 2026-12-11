
FROM node:20-alpine AS builder

WORKDIR /app

COPY package.json yarn.lock ./
RUN yarn install --frozen-lockfile

COPY . .

# The TMDB key is not baked into the frontend.
ENV VITE_APP_API_ENDPOINT_URL=/api/tmdb

RUN yarn build

# Production stage: patched, non-root Nginx
FROM nginxinc/nginx-unprivileged:stable-alpine

USER root

# Remove unused version-pinned modules and install patched Nginx
RUN sed -i '/^nginx=/d' /etc/apk/world \
    && apk del nginx-module-geoip nginx-module-image-filter nginx-module-njs nginx-module-xslt \
    && apk add --no-cache nginx \
    && apk upgrade --no-cache \
    && nginx -v

COPY nginx.conf /etc/nginx/conf.d/default.conf
COPY --from=builder /app/dist /usr/share/nginx/html

EXPOSE 8080

# Explicitly run Nginx as non-root
USER 101
