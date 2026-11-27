FROM node:18-alpine AS builder
WORKDIR /app
COPY package.json yarn.lock ./
RUN yarn install --frozen-lockfile
COPY . .
# The TMDB key is NOT baked in: the browser calls /api/tmdb on the backend,
# which adds the key server-side.
ENV VITE_APP_API_ENDPOINT_URL=/api/tmdb
RUN yarn build

FROM nginxinc/nginx-unprivileged:stable-alpine
COPY nginx.conf /etc/nginx/conf.d/default.conf
COPY --from=builder /app/dist /usr/share/nginx/html
EXPOSE 8080
