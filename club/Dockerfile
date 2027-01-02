FROM node:22-alpine
WORKDIR /app
COPY package.json package-lock.json* ./
RUN npm install --omit=dev
COPY server.mjs push.mjs rating.mjs league.mjs events.mjs ota.json ./
COPY ota ./ota
COPY packs ./packs
ENV PORT=8080
EXPOSE 8080
CMD ["node", "server.mjs"]
