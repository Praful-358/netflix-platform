
# Stage 1: Install production dependencies
FROM node:20-alpine AS dependencies

WORKDIR /app

# Upgrade npm to address vulnerabilities in bundled npm dependencies
RUN npm install -g npm@11.21.3

COPY package.json package-lock.json ./

RUN npm ci --omit=dev && npm cache clean --force


# Stage 2: Production runtime
FROM node:20-alpine AS production

# Upgrade npm in the final runtime image
RUN npm install -g npm@11.21.3

ENV NODE_ENV=production

WORKDIR /app

# Copy only required application files
COPY --from=dependencies --chown=node:node /app/node_modules ./node_modules
COPY --chown=node:node package.json ./
COPY --chown=node:node src ./src

# Run as non-root user
USER node

EXPOSE 3000

CMD ["node", "src/server.js"]
