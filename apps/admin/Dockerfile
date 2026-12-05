# VillageNova Next.js Supervisor Web Admin Portal Production Container (v1.0.0-live)
FROM node:20-alpine AS builder
WORKDIR /app
COPY package.json package-lock.json ./
RUN npm ci --no-audit --no-fund
COPY . .
ARG NEXT_PUBLIC_API_URL=https://api.villagenova.in/v1
ENV NEXT_PUBLIC_API_URL=${NEXT_PUBLIC_API_URL}
RUN npm run build

FROM node:20-alpine AS runner
WORKDIR /app
ENV NODE_ENV=production
ENV PORT=3000
RUN addgroup -S villagenova && adduser -S villagenova -G villagenova
COPY --from=builder --chown=villagenova:villagenova /app/package.json ./
COPY --from=builder --chown=villagenova:villagenova /app/package-lock.json ./
COPY --from=builder --chown=villagenova:villagenova /app/node_modules ./node_modules
COPY --from=builder --chown=villagenova:villagenova /app/.next ./.next
COPY --from=builder --chown=villagenova:villagenova /app/next.config.mjs ./next.config.mjs
USER villagenova
EXPOSE 3000
CMD ["npm", "run", "start"]
