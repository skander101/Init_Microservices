FROM node:18-alpine
WORKDIR /app
COPY package*.json ./
RUN npm ci --omit=dev
COPY app.js ./
COPY src ./src
EXPOSE 8083
CMD ["node", "src/server.js"]
