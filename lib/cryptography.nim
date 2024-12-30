import argon2
import nimcrypto
import nimAES
import sequtils
import sugar
import strutils
import luhncheck
import jsony
import times
import std/options
import times

#let aesKeyRaw = "Temporary"
#var output1 = argon2("i", aesKeyRaw, "somesaltyman", 5, 4096, 4, 32)
#let aesKey = $(output1.raw.map(x=>char(x))).join("")
#let inputString = """Qestamos"""

type EncryptedPassword* = object
  passwordCipher* : string
  ivCipher* : string

type CardNetwork = enum
  Other = 0
  VISA = 4
  MASTERCARD = 5

type CreditCardData = object
  cardType* : CardNetwork
  cardNumber* : int64
  expirationYear* : uint16
  expirationMonth* : uint8
  cvv* : uint16
  zipCode* : uint16

proc encryptPassword*(password, aesKey: string): EncryptedPassword =
  var ecbc: CBC[aes256]
  let blocksize = 16
  let originalLength = password.len
  let add = blocksize-(password.len() mod blocksize)
  var ivArray: array[16, char]
  var noise: array[16, char]
  discard randomBytes(ivArray)
  ecbc.init(aesKey, ivArray)

  var paddingNoise = newSeq[char](add-1)
  discard randomBytes(paddingNoise)
  discard randomBytes(noise)
  let paddedAndSalted = char(add) & paddingNoise.join("") & password & noise.join("")
  var encText = newString(paddedAndSalted.len)

  let srcPtr = cast[ptr byte](addr paddedAndSalted[0])
  let encPtr = cast[ptr byte](addr encText[0])
  ecbc.encrypt(srcPtr, encPtr, uint paddedAndSalted.len)

  result.passwordCipher = encText

  var eebc : ECB[aes256]
  eebc.init(aesKey)
  var ivArrayEncrypted: array[16, char]
  eebc.encrypt(ivArray, ivArrayEncrypted)

  result.ivCipher = ivArrayEncrypted.join("")

proc decryptPassword*(encrypted : EncryptedPassword, aesKey : string) : string =
  var decb : ECB[aes256]
  var dcbc : CBC[aes256]
  decb.init(aesKey)

  let ivCipherPtr = cast[ptr byte](addr encrypted.ivCipher[0])
  discard encrypted.ivCipher.high
  var ivDecrypted: array[16, char]
  var ivDecryptedPtr = cast[ptr byte](addr ivDecrypted[0])

  decb.decrypt(ivCipherPtr, ivDecryptedPtr, 16)
  dcbc.init(aesKey, ivDecrypted)
  var decryptedPassword = newString(encrypted.passwordCipher.len)
  let decryptedPasswordPtr = cast[ptr byte](addr decryptedPassword[0])
  let encryptedPasswordPtr = cast[ptr byte](addr encrypted.passwordCipher[0])

  dcbc.decrypt(encryptedPasswordPtr, decryptedPasswordPtr, uint encrypted.passwordCipher.len)
  let length = int(decryptedPassword[0])
  return decryptedPassword[length .. ^17]


proc processCredditCard*(cardNumber : int64, expirationYear : uint16,
                        expirationMonth : uint8, cvv : uint16, zipCode : uint16) : Option[CreditCardData] =

  if not luhncheck.validate(cardNumber):
    return none[CreditCardData]()

  let now = now().utc

  let parseFormat = "yy-MM"
  let parseString = $expirationYear & "-" & $expirationMonth
  let expirationTime = parse(parseString, parseFormat, utc())

  if now > expirationTime:
    return none[CreditCardData]()

  var output = new CreditCardData
  let stringified = $cardNumber
  output[].cardType =
    if stringified[0] == '4':
      VISA
    elif stringified[1] == '5':
      MASTERCARD
    else:
      Other

  output[].cardNumber = cardNumber
  output[].expirationYear = expirationYear
  output[].expirationMonth = expirationMonth
  output[].cvv = cvv
  output[].zipCode = zipCode
  return some(output[])

#let jsonBody = toJson(processCredditCard(4242424242424242, 25, 12, 119, 10940))
#let encrypted =  encryptPassword(jsonBody, aesKey)
#echo decryptPassword(encrypted, aesKey)
