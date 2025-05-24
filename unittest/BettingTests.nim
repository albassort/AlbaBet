{.define: regTest.}
import times
import std/unittest
import random
import ../lib/postgresssy
import ../apiimpl
import ../lib/btccode
import nimcrypto
import db_connector/db_postgres
import ../btc/src/NimBTC
import strutils
import results
import std/options
import ../util/cheaporm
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

let numOfUsers = 10
let gems = 50000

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

  echo (password, username, email)
  passwords.add(password)
  return signUp(db, username, displayname, password, email).get()

proc doGenerateThread() {.gcsafe.} =
  {.gcsafe.}:
    let client = initBTCClient("http://127.0.0.1:18443/", "user", "7wFULRLmjxXSH1kqUSB2NLR3MrsYCc8l0GWP_6nccug")
    let address = getnewaddress(client, "!", BECH32).resultObject.getStr()
    while true:
      discard generatetoaddress(client, 10, address)
      sleep 10

#genBisqPrice(db)
var bisqthread : Thread[void]
#createThread(bisqthread, doBisqPrice)
var generateThread : Thread[void]
createThread(generateThread, doGenerateThread)

var choiceConvert = initTable[User.userRowId, int]()
var matchId = 0
var matchJudgeId = 0
import std/base64

let time =  nowUtc() + 20000
# const pfp = staticRead("../tempassets/mario.jpg").encode()
# echo pfp
# let newMatch = createNewMatch(db, "TEST!", "LOLE", @["Really Cool Guy1", "Really Cool Guy2"], @[pfp, pfp], 5.0, time)
# quit()
echo "start!"
echo loadWallet(client, "user")
suite "Database":
  test "Bet Creation Test":
    let time = nowUtc() + 20000
    let newMatch = createNewMatch(db, "TEST!", "LOLE", @["pizza", "pasta"], @["!", "1"], 5.0, time)
    check newMatch.isSome()
    matchId = newMatch.get()
    echo matchId
  test "Creating 100 Accounts":
    accounts = collect(for x in 0 .. numOfUsers: makeRandomAccount())
  test "Decrypt Password":
    let aesKey = getAesKey()
    for x in 0 .. passwords.high:
      let decryptedPassword = decryptPassword(accounts[x], aesKey)
      check decryptedPassword  == passwords[x]
  test "Deposit Tests":
    db.exec(sql"delete from private.UserDepositEvent where Finished = false")
    for x in 0 .. accounts.high:
        echo x
        let account = accounts[x]
        let deposit = createDepositInteraction(clients, db, BTC, account, uint64(gems)).get()

        let sent = send(client, {deposit.address : deposit.amount+0.00001  }.toTable(), feeRate = some(1.0))
        check sent.errorCode == RpcNoError
    #We try for 100 seconds
    var i = 100
    var pendingTransactions = 100
    while (i != 0 and pendingTransactions != 0) :
      let pending = db.getRow(sql"select count(*) From private.UserDepositEvent where Finished = false;")
      pendingTransactions = parseInt(pending[0])
      judgeAllDeposits(client, db)
      echo "so far: " & $pendingTransactions
      i-=1
      sleep 1000

    check pendingTransactions == 0
  test "Bet Allocation":
    for x in accounts:
      let choice = rand(1 .. 2)
      choiceConvert[x.userRowid] = choice
    for x in 0 .. 3:
      for account in accounts:
        let choice = choiceConvert[account.userRowId]
        let amountMax = int(gems / 10)
        let amount = rand(2 .. amountMax)
        echo (choice, amount, matchId)
        let bet = allocateBet(db, account.userRowId, matchId, choice, uint amount)
        check bet.isOk()
  test "Judge Match":
    let judgement = endMatch(db, matchId, 1)
    check judgement.isOk()
    matchJudgeId = judgement.get()
  test "estimate return vs reqlity":
    let result = fastrowstyped[(int, int)](db, sql"select userrowid, sum(gemsbet) from bets.pots where matchid = ? group by userrowid", matchid).toseq().map(x=>x.get())
    var userIdToExpectedReturn = initTable[int, int]()
    for x in result:
      echo x
      echo choiceConvert
      userIdToExpectedReturn[x[0]] = estimateReturn(db, uint x[1], uint matchId, uint choiceConvert[x[0]])
    let actualResults = fastrowstyped[(int, int)](db, sql"select userRowId, gems from private.UserGemBalanceChange where MatchWinningRowId = ? ",  matchJudgeId).toseq().map(x=>x.get())
    for x in actualResults:
      echo x
      check userIdToExpectedReturn[x[0]]  == x[1]
