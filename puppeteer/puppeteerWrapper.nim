import net
import std/base64
import std/monotimes
import tables
import sets
import std/options
import pretty
import strutils
import std/endians  
import json
import jsony
import os
import sequtils
import sugar
import results 
import ./parsers
type 
  PuppeteerRpcFuncs* = enum
    GoToPage = "goToPage",
    DumpPage = "dumpPage",
    Reload = "reload",
    Ping = "ping",
    GetUrl = "getURl"
  PuppeteerError* = enum
    TimedOut, Dead
  PuppeteerRequest* = object
    case call* : PuppeteerRpcFuncs:
      of GoToPage:
        url* : string 
        waitForNetwork* = false 
      of DumpPage:
        includeNetwork* : bool
      of Reload, Ping, GetUrl:
        unused* : bool
  PuppeteerResponse* = object
    body* : string
    headers* : Table[string, string] 
    url* : string
  PageDump* = object
    html* : string
    status* : int
    responses* : Table[string, PuppeteerResponse]
  ImageDataAndType* = object
    data* : string
    format* : string
proc `$`(a :  PuppeteerRequest): string =
  var intermidiate = newJObject()
  intermidiate["params"] = newJObject()
  for key, val in fieldPairs[PuppeteerRequest](a):
    if key == "call":
      intermidiate["func"] = %* $val  
    else:
      intermidiate["params"][key] = %* $val  
  result = intermidiate.toJson()

proc recvJson(a : Socket, timeout = -1) : string = 

  var data : array[9, byte]
  var littleEndian : array[8, byte]
  var jsonData : string
  var results : seq[string]
  while true:
    discard a.recv(addr data[0], 9, timeout = timeout)
    swapEndian64(addr littleEndian[0], addr data[1])
    let ending  = cast[bool](data[0])
    var jsonLength = cast[int64](littleEndian)
    discard a.recv(jsonData, jsonLength, timeout = timeout)
    result.add(jsonData) 
    if ending:
      break

proc requestPuppeteer*(a : Socket, request : PuppeteerRequest) : Result[JsonNode, PuppeteerError] =
  let ping = PuppeteerRequest(call: Ping )
  a.send($ping)
  try:
    echo "1"
    discard a.recvJson(15000)

  except CatchableError as e:      
    echo e[]
    return err Dead

  echo "2"
  a.send($request)
  let t1 = getMonoTime()
  result = 
    try:
      ok parseJson(a.recvJson(15000))
    except Exception as e:      
      echo "MY ERROR:"
      echo getMonoTime()-t1
      echo e[]
      echo "=="
      err TimedOut

proc teamToImage*(dump : PageDump, hltvData : seq[HltvMatch], urls: var HashSet[string]): Table[string, ImageDataAndType] = 
  var imgData = newTable[string, string]()
  var picUrlToName = newTable[string, string]()
  var imageToUrl = initTable[string, ImageDataAndType]() 

  for match in hltvData:
    let players = @[match.playerLeft, match.playerRight] 
    for player in players:
      if player.isNone():
        continue
      let playerGot = player.get()
      picUrlToName[playerGot.playerImg] = playerGot.playerName
      urls.incl(playerGot.playerImg)
  for url in urls:
    if url notin dump.responses: 
      echo "not found:"
      echo url
      continue
    echo "found: " & url
    let data = dump.responses[url].body 
    let imageFormat = dump.responses[url].headers["content-type"]
    let output = new ImageDataAndType
    output[].data = data 
    output[].format = imageFormat
    #TODO: This doesn't handle all image formats.
    imageToUrl[picUrlToName[url]] = output[]

  result = imageToUrl
 
when isMainModule:
  let socket = newSocket(AF_UNIX,SOCK_SEQPACKET, IPPROTO_IP)
  connectUnix(socket, "./puppeteer.sock")
  let pageRequest = PuppeteerRequest(call: GoToPage, url : "https://www.hltv.org/matches/2379359/pain-vs-mouz-pgl-cluj-napoca-2025")
  let dumpRequest = PuppeteerRequest(call: DumpPage, includeNetwork : true)

  discard requestPuppeteer(socket, pageRequest).get()
  let dump = requestPuppeteer(socket, dumpRequest).get().to(PageDump)
  let url ="https://img-cdn.hltv.org/teamlogo/x7znFH8_QjLXOQRyR2y7Xp.png?ixlib=java-2.1.0&w=100&s=9d82f86f4573bab52b77611afcddb595"
  var i = 0 
  for key,val in dump.responses.pairs:
    let contenttype = val.headers.getOrDefault("content-type")
    if contenttype.contains("image"):
        let format = contenttype.split("/")[1]
        writeFile($i & "." & format, decode(val.body))
        i+=1
