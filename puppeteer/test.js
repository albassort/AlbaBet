
var AsyncLock = require('async-lock');
var lock = new AsyncLock();

const puppeteer = require('puppeteer-extra');
const StealthPlugin = require('puppeteer-extra-plugin-stealth');

const { SeqpacketServer, SeqpacketSocket } = require('node-unix-socket');
const os = require('os');
const path = require('path');
const fs = require('fs');

const bindPath = path.resolve('./puppeteer.sock');
const sizeLimit = Number(fs.readFileSync("/proc/sys/net/core/wmem_max").toString("utf8"))
try {
  fs.unlinkSync(bindPath);
} catch (e) { }

const server = new SeqpacketServer();
server.listen(bindPath);
puppeteer.use(StealthPlugin());
let browser;
let pages = {}
let pageResponses = {}
async function init() {
  browser = await puppeteer.launch(
    {
      headless: false,
      userDataDir: './puppeteer'
    }
  );
}

async function newPage(ip) {
  if (ip in pages) {
    await pages[ip].close()
  }
  pages[ip] = await browser.newPage();
  pageResponses[ip] = {}
  pages[ip].on('response', async (response) => {
    try {
      let obj = {
        headers: response.headers(),
        body: await response.text(),
        url: response.url()
      }

      pageResponses[ip][response.url()] = obj
    }
    catch (e) {
      return
    }
  })

}
async function gotoPage(url, id, waitForNetwork = false) {
  pageResponses[id] = {}
  console.log(url)
  console.log(pages)

  await pages[id].goto(url)
  if (waitForNetwork) {
    await pages[id].waitForFunction(
      'window.performance.timing.loadEventEnd - window.performance.timing.navigationStart >= 100'
    );
  }
}

async function getPageData(id, exportResponses) {
  console.log("id" + id)

  console.log("pages" + pages)
  const html = await pages[id].content();
  console.log(exportResponses)
  if (exportResponses) {
   console.log(pageResponses) 
      console.log(pageResponses[id])
    return {
      "responses": pageResponses[id],
      "html": html
    }
  }
  return {
    "html": html,
  }
}

(async () => {
  await init()
})()
async function parseReqeust(json, id) {
  let response = {}
  let func = json.func;
  let params = json.params

  await pages[id].bringToFront()
  switch (func) {
    case "goToPage":
      if (!("url" in params)) {
        return {
          status: -1
        }
      }
      
      await gotoPage(params.url, id)
      break;
    case "dumpPage":
      console.log("DUMPING")
      let data = await getPageData(id, params.includeNetwork)
      response = data
    case "reload":
      await pages[id].reload()
      break;
  }
  return response
}

let idCounter = 0

//only  put the raw json in here please
function splitBuffer(buffer, maxLength) {
  let result = []
  if (maxLength > buffer.length - 16) {
    let numbers = Buffer.alloc(9)
    numbers.writeUInt8(1, 0)
    numbers.writeBigInt64BE(BigInt(buffer.length), 1)
    let resultBuffer = Buffer.concat([numbers, buffer])
    result.push(resultBuffer)
    return result;
  }
  let totalSent = 0
  let length = buffer.length
  while (true) {
    let totalTransfer = maxLength -9 
    let toTransfer = 0
    if (totalSent + totalTransfer > length) {
      toTransfer = length - totalSent
    }
    else {
      toTransfer = totalTransfer
    }
    let numbers = Buffer.alloc(9)

    numbers.writeUInt8(
      toTransfer == totalTransfer
        ? 0 : 1, 0);
    numbers.writeBigInt64BE(BigInt(toTransfer), 1)


    let newBuffer = buffer.slice(totalSent, totalSent+ toTransfer)

    result.push(Buffer.concat([numbers, newBuffer]))

    totalSent += toTransfer
    if (toTransfer != totalTransfer) {
      break
    }

  }
  return result;
}

server.on('connection', async (socket, bindPath) => {

  idCounter += 1
  let id = structuredClone(idCounter)
  socket.on('end', async () =>{
    
    await pages[id].close()
  })
  socket.on('data', async (buff) => {
    lock.acquire('key', async () =>{
  if (!(id in pages)) {
      console.log("NOT FOUND")
      await newPage(id)
    }
    response = {}
    console.log(id)
    try {
      let stringified = buff.toString('utf8')
      let request = JSON.parse(stringified)
      response = await parseReqeust(request, id)
    }
    catch (e) {
      console.log(e)

    }
    console.log('response section')
    let stringified = JSON.stringify(response)

    let length = stringified.length
    let resultBuffer = Buffer.alloc(8)
    resultBuffer.writeBigInt64BE(BigInt(length))
    let jsonBuffer = Buffer.from(stringified)

    let buffers = splitBuffer(jsonBuffer, 1000)

    buffers.forEach(x => {
      /*
      console.log(x.length)
      console.log(x.toString('utf8', 0, 100))

      console.log(x.toString('utf8', x.length-100, x.jength))*/
      socket.write(x)
    })
 

    })
   });
});


