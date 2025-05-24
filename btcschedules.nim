import osproc
import schedules, times, asyncdispatch
import strutils
import os
import db_connector/db_postgres
import ./apiimpl
import btc/src/NimBTC
import lib/[postgresssy, btccode, cryptography]
import ./util/cheaporm

proc genBisqPrice*(db : DbConn) =
  let price = execProcess("""java -jar /mnt/coding/QestBet/src/bisq/cli.jar --password="" --currency-code='usd' getbtcprice""" )
  let noComma = price.replace(",", "")[0 .. ^2]
  echo noComma
  db.exec(sql"INSERT INTO private.BisqPrice(price, cointype) VALUES(?,?)", noComma,  "BTC")

proc genBisqPriceThread() {.gcsafe.} =
  let db = makeNewDbConn()
  while true:
    genBisqPrice(db)
    sleep 10000

proc judgeDeposits() {.gcsafe.} =
  let client = initBTCClient("http://127.0.0.1:38332/", "user", "7wFULRLmjxXSH1kqUSB2NLR3MrsYCc8l0GWP_6nccug")
  let db = makeNewDbConn()
  while true:
    judgeAllDeposits(client, db)
    sleep 2000

proc startWorkers*() =
  var t1 : Thread[void]
  var t2 : Thread[void]
  createThread(t1, genBisqPriceThread)
  createThread(t2, judgeDeposits)
  joinThread(t2)
when isMainModule:
  startWorkers()
