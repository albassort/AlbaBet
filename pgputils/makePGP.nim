import nimPGP
import std/cmdline
import tables
import strformat
import os
let params =  commandLineParams()
let filename = params[0]
let password = params[1]

let encryptionKeys = newSubKey({ForTransport,  ForStorageEncryption}, Cv25519)
let signingKeys = newSubKey({ForCertOfOtherKeys,  ForSigning, ForAuthentication}, Cv25519)

let cert = newCert(@[encryptionKeys, signingKeys], Cv25519)
let handler = newPasswordHandler password
let encrypted = encryptKeys(cert, handler)

let publicPath = &"./keys/{filename}-public.pgp"
let privatePath = &"./keys/{filename}-private.pgp"
doAssert(not fileExists(publicPath))
doAssert(not fileExists(privatePath))

writeFile(publicPath, encrypted.public)
writeFile(privatePath, encrypted.private)
