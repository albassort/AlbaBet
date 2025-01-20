
import nimPGP
import std/cmdline
import tables
import strformat
import strutils
import os
let params =  commandLineParams()
let filename = params[0]
let password = params[1]
let message = params[2]
let private = readFile("./keys/" & filename & "-private.pgp")
let handler = newPasswordHandler password
echo signMessage(PrivateKey(private), message, passwordHandler = handler).replace("\n", "")
