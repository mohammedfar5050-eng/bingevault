'use strict';
const config = require('./config');
const { createApp } = require('./app');

const app = createApp();
app.listen(config.port, '0.0.0.0', () => {
  console.log(`BingeVault API listening on http://0.0.0.0:${config.port}`);
});
