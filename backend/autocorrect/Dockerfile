FROM node:24-bookworm-slim
WORKDIR /app
COPY --chmod=0644 package.json package-lock.json ./
RUN npm ci --omit=dev --ignore-scripts && install -d -o node -g node /data
COPY --chmod=0644 server.mjs completion.mjs quota.mjs ./
USER node
ENV NODE_ENV=production QUOTA_DATABASE=/data/quota.sqlite
EXPOSE 8080
CMD ["node", "server.mjs"]
