
const { SeqpacketServer, SeqpacketSocket } = require('node-unix-socket');
const client = new SeqpacketSocket();
client.connect("puppeteer.sock", () => {
  const data = ['hello, ', 'w', 'o', 'r', 'l', 'd'];

  for (const str of data) {
    client.write(Buffer.from(str));
  }
  client.end();
});
