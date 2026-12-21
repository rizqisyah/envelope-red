FROM node:22-slim AS builder
WORKDIR /app
ENV PLAYWRIGHT_SKIP_BROWSER_DOWNLOAD=1
COPY package.json package-lock.json ./
RUN npm ci
COPY . .
ARG VITE_API_BASE_URL=https://apiv2.qinvi.id/api
ARG VITE_DEFAULT_SLUG=tema-envelop-red
ENV VITE_API_BASE_URL=$VITE_API_BASE_URL
ENV VITE_DEFAULT_SLUG=$VITE_DEFAULT_SLUG
RUN NODE_OPTIONS="--max-old-space-size=512" npx vite build

FROM nginx:alpine AS runner
COPY --from=builder /app/dist /usr/share/nginx/html
RUN printf 'server {\n  listen 80;\n  listen 3000;\n  server_name _;\n  root /usr/share/nginx/html;\n  index index.html;\n  location = /TemaEnvelopRed {\n    return 301 /TemaEnvelopRed/;\n  }\n  location /TemaEnvelopRed/ {\n    alias /usr/share/nginx/html/;\n    try_files $uri $uri/ /TemaEnvelopRed/index.html;\n  }\n  location / {\n    try_files $uri $uri/ /index.html;\n  }\n}\n' > /etc/nginx/conf.d/default.conf
EXPOSE 80 3000
CMD ["nginx", "-g", "daemon off;"]
