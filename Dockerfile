FROM nodered/node-red:latest

# Install Node-RED dependencies
RUN npm install --no-audit --no-update-notifier --no-fund --save --save-prefix="~" --production \
    node-red-contrib-cron-plus \
    node-red-contrib-postgresql \
    node-red-node-openweathermap
