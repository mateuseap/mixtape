FROM node:22-alpine AS build
WORKDIR /app
RUN apk add --no-cache python3 make g++
RUN corepack enable
COPY pnpm-workspace.yaml package.json pnpm-lock.yaml ./
COPY client/package.json ./client/package.json
COPY server/package.json ./server/package.json
RUN pnpm install --frozen-lockfile
COPY client ./client
COPY server ./server
RUN pnpm --filter client build
# Only what runs goes to the image, without what builds and tests it.
RUN rm -rf node_modules client/node_modules server/node_modules && pnpm install --frozen-lockfile --prod --filter server

FROM node:22-alpine AS runtime
WORKDIR /app
# What Alpine fixed since the base was built. Nothing here installs packages, so the installers of the base leave too.
RUN apk upgrade --no-cache && rm -rf /usr/local/lib/node_modules /opt/yarn-*
COPY --from=build /app/node_modules ./node_modules
COPY --from=build /app/server ./server
COPY --from=build /app/client/dist ./server/public
ENV NODE_ENV=production
EXPOSE 3000
USER node
CMD ["node", "server/src/server.js"]
