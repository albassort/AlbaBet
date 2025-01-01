{.define: regTest.}
import std/unittest
import random
import ../lib/postgresssy
import ../api
import ../lib/btccode
import nimcrypto
import db_connector/db_postgres
import ../btc/src/NimBTC
import strutils
import results
import std/options
import ../lib/cheaporm
import json
import os
import sugar
import sequtils
import ../btcschedules
import tables

randomize()

let db = db_postgres.open("/run/postgresql", "new_user", "password", "qbet")
let client = initBTCClient("http://127.0.0.1:18443/", "user", "7wFULRLmjxXSH1kqUSB2NLR3MrsYCc8l0GWP_6nccug")
let clients = CryptoClients(btc : client)

var accounts : seq[User]
var passwords : seq[string]

let numOfUsers = 100
let gems = 50000
genBisqPrice(db)
proc createHexStr(a : openArray[byte]) : string =
  for x in 0 .. a.high:
    result.add toHex(a[x])

proc makeRandomAccount() : User =
  var passwordArray: seq[byte]
  var userNameArray: array[12, byte]
  var displayNameArray : array[12, byte]
  var emailArray: array[10, byte]
  passwordArray.setLen(rand(11 .. 36))
  discard randomBytes(passwordArray)
  discard randomBytes(userNameArray)
  discard randomBytes(displayNameArray)
  discard randomBytes(emailArray)

  let password =  createHexStr(passwordArray)
  let username = createHexStr(userNameArray)
  let displayname = createHexStr(displayNameArray)
  let email = createHexStr(emailArray) & "@test.com"

  passwords.add(password)
  return signUp(db, username, displayname, password, email).get()

proc doBisqPrice() =
  let db = db_postgres.open("/run/postgresql", "new_user", "password", "qbet")
  while true:
    genBisqPrice(db)
    sleep 3000

proc doGenerateThread() {.gcsafe.} =
  {.gcsafe.}:
    let client = initBTCClient("http://127.0.0.1:18443/", "user", "7wFULRLmjxXSH1kqUSB2NLR3MrsYCc8l0GWP_6nccug")
    let address = getnewaddress(client, "!", BECH32).resultObject.getStr()
    while true:
      discard generatetoaddress(client, 10, address)
      sleep 10

genBisqPrice(db)
var bisqthread : Thread[void]
createThread(bisqthread, doBisqPrice)
var generateThread : Thread[void]
createThread(generateThread, doGenerateThread)

var userToWithdrawalSingle = newTable[int, int]()
var userToWithdrawalGroup = newTable[int, int]()

var addressesSingle : seq[string]
var addressesGroup : seq[string]
accounts = collect(for x in 0 .. numOfUsers: makeRandomAccount())

for x in 0 .. accounts.high:
    let account = accounts[x]
    echo "create deposit:"
    let deposit = createDepositInteraction(clients, db, BTC, account, uint64(gems))
    echo deposit
    echo x
    let sent = send(client, {deposit.address : deposit.amount  }.toTable(), feeRate = some(1.0))

var i = 100
var pendingTransactions = 100
while (i != 0 and pendingTransactions != 0) :
  echo i
  let pending = db.getRow(sql"select count(*) From private.UserDepositEvent where Finished = false;")
  pendingTransactions = parseInt(pending[0])
  judgeAllDeposits(client, db)
  echo "so far: " & $pendingTransactions
  i-=1
  sleep 1000
