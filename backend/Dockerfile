FROM node:22-alpine
WORKDIR /workspace
COPY shared ./shared
COPY backend/package*.json ./backend/
WORKDIR /workspace/backend
RUN npm install
COPY backend/tsconfig.json ./
COPY backend/src ./src
RUN npm run build
EXPOSE 3000
CMD ["npm", "start"]
