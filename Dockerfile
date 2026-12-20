FROM node:20-alpine
RUN apk add --no-cache tzdata
ENV TZ=Asia/Jakarta
WORKDIR /app
COPY backend/package.json backend/package-lock.json ./backend/
RUN cd backend && npm ci --omit=dev
COPY backend ./backend
COPY frontend ./frontend
RUN mkdir -p /data && chown node:node /data
USER node
EXPOSE 3000
CMD ["node","backend/server.js"]
