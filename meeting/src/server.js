const app = require('./app');

const Eureka = require('eureka-js-client').Eureka;

const PORT = process.env.PORT || 8083;

const eurekaClient = new Eureka({
  instance: {
    app: 'MEETING',
    instanceId: `meeting:${PORT}`,
    hostName: 'localhost',
    ipAddr: '127.0.0.1',
    statusPageUrl: `http://localhost:${PORT}/api/meetings/hello`,
    port: { '$': Number(PORT), '@enabled': 'true' },
    vipAddress: 'meeting',
    secureVipAddress: 'meeting',
    dataCenterInfo: {
      '@class': 'com.netflix.appinfo.InstanceInfo$DefaultDataCenterInfo',
      name: 'MyOwn'
    }
  },
  eureka: {
    host: 'localhost',
    port: 8761,
    servicePath: '/eureka/apps/',
    maxRetries: 10,
    requestRetryDelay: 2000
  }
});

const server = app.listen(PORT, () => {
  console.log(`meeting microservice running on http://localhost:${PORT}`);
  console.log(`Swagger UI: http://localhost:${PORT}/swagger-ui`);
  eurekaClient.start((error) => {
    if (error) {
      console.error('Eureka registration failed:', error.message || error);
    } else {
      console.log(`Registered in Eureka as meeting:${PORT}`);
    }
  });
});

function shutdown() {
  eurekaClient.stop(() => server.close(() => process.exit(0)));
}

process.on('SIGINT', shutdown);
process.on('SIGTERM', shutdown);
