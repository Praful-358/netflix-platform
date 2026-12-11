
FROM node:20-alpine AS builder

WORKDIR /app

COPY package.json yarn.lock ./
RUN yarn install --frozen-lockfile

COPY . .

# The TMDB key is not baked into the frontend.
ENV VITE_APP_API_ENDPOINT_URL=/api/tmdb

RUN yarn build

# Production stage: non-root Nginx
FROM nginxinc/nginx-unprivileged:stable-alpine

# Update Alpine packages to include available security fixes
USER root
RUN apk upgrade --no-cache

COPY nginx.conf /etc/nginx/conf.d/default.conf
COPY --from=builder /app/dist /usr/share/nginx/html

EXPOSE 8080

# Explicitly run Nginx as non-root
USER 101
