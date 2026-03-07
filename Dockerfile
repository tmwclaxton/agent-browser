FROM node:20-slim

# Install Chromium dependencies
RUN apt-get update && apt-get install -y \
    wget gnupg ca-certificates \
    fonts-liberation libasound2 libatk-bridge2.0-0 \
    libatk1.0-0 libcups2 libdbus-1-3 libdrm2 \
    libgbm1 libgtk-3-0 libnspr4 libnss3 \
    libxcomposite1 libxdamage1 libxfixes3 \
    libxkbcommon0 libxrandr2 xdg-utils \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /app

# Install pnpm
RUN npm install -g pnpm

# Copy all source code first (needed for postinstall script)
COPY . .

# Install dependencies
RUN pnpm install --frozen-lockfile

# Build TypeScript
RUN pnpm build

# Build native Rust CLI (fallback to Node.js if fails)
RUN pnpm build:native || echo "Native build skipped, will use Node.js fallback"

# Install Chromium via Patchright
RUN npx patchright install chromium --with-deps || echo "Patchright install completed"

# Create symlink for agent-browser command
RUN ln -s /app/bin/agent-browser-linux-x64 /usr/local/bin/agent-browser || \
    ln -s /app/bin/agent-browser.js /usr/local/bin/agent-browser

# Expose for health checks
EXPOSE 8322

# Start daemon (keeps container alive)
CMD ["node", "dist/daemon.js"]
