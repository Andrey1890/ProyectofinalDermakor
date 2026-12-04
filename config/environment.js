'use strict';

module.exports = function (environment) {
  const ENV = {
    modulePrefix: 'dermakor-ember',
    environment,
    rootURL: '/',
    locationType: 'hash',
    EmberENV: {
      EXTEND_PROTOTYPES: false,
      FEATURES: {},
    },

    APP: {
      API_BASE_URL:
        process.env.DERMAKOR_API_URL || 'https://dermakorbackendapi.vercel.app',
    },
  };

  if (environment === 'test') {
    ENV.locationType = 'none';
    ENV.APP.LOG_ACTIVE_GENERATION = false;
    ENV.APP.LOG_VIEW_LOOKUPS = false;
    ENV.APP.rootElement = '#ember-testing';
    ENV.APP.autoboot = false;
  }

  if (environment === 'production') {
    ENV.rootURL = process.env.EMBER_BASE_URL || '/ProyectofinalDermakor/';
    ENV.locationType = 'hash';
  }

  return ENV;
};
