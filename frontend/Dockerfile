FROM node:20-alpine

WORKDIR /app

COPY package*.json ./
RUN npm install

COPY . .

# build do qwik
RUN npm run build

EXPOSE 5173

# SSR server
CMD ["npm", "run", "start", "--", "--host"]

