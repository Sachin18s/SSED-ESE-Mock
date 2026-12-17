FROM node:20-alpine AS build
WORKDIR /app
COPY package.json .
RUN npm install --no-audit
COPY . .
ARG RELEASE=1.0.0
RUN sed -i "s|</title>| $RELEASE</title>|" index.html && npm run build
FROM nginx:1.28-alpine
COPY nginx.conf /etc/nginx/conf.d/default.conf
COPY --from=build /app/dist /usr/share/nginx/html
EXPOSE 80
