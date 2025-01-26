import strutils
import net
import std/endians
let x : uint64 = uint 1333121475640692870
var y : uint64
swapEndian64(addr y, addr x)
let socket = newSocket()
let channel = cast[array[0 .. 7, char]](x)
echo channel
socket.connect("127.0.0.1", Port(5100))
socket.send(channel.join("") & "Hello!")
