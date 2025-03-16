import net
import std/endians  
import json
import strutils
proc recvJson(a : Socket, timeout = -1) : string = 
  var data : array[9, byte]
  var littleEndian : array[8, byte]
  var jsonData : string
  while true:
    discard a.recv(addr data[0], 9, timeout = timeout)
    swapEndian64(addr littleEndian[0], addr data[1])
    let ending  = cast[bool](data[0])
    var jsonLength = cast[int64](littleEndian)
    discard a.recv(jsonData, jsonLength, timeout = timeout)
    result.add(jsonData) 
    if ending:
      break

  echo parseJson(result.join(""))

var socket = newSocket(AF_UNIX,SOCK_SEQPACKET, IPPROTO_IP)
connectUnix(socket, "temp.sock")
socket.send("!")
echo socket.recvJson()
