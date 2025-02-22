import net
import pretty
import strutils
import std/endians  
import json
import jsony
import os
import sequtils
import sugar
let gotoPage = %*
  {"func" : "goToPage",
    "params" : %* {
      "url"  : "https://discord.com"
  }
}

let dumpPage = %*
  {"func" : "dumpPage",
    "params" : %* {
      "includeNetwork" : true
  }
}


proc recvJson(a : Socket) : string = 

  var data : array[9, byte]
  var littleEndian : array[8, byte]
  var jsonData : string
  var results : seq[string]
  while true:
    discard a.recv(addr data[0], 9)
    swapEndian64(addr littleEndian[0], addr data[1])
    let ending  = cast[bool](data[0])
    var jsonLength = cast[int64](littleEndian)
    discard a.recv(jsonData, jsonLength)
    result.add(jsonData) 
    if ending:
      break
       
let socket = newSocket(AF_UNIX,SOCK_SEQPACKET, IPPROTO_IP)
connectUnix(socket, "./puppeteer.sock")
socket.send(gotoPage.toJson())
echo socket.recvJson()
socket.send(dumpPage.toJson())
for x in parseJson(socket.recvJson())["responses"].keys:
  echo x
