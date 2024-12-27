import ../btc/src/NimBTC
import Json
import pretty
import sequtils
import tables
import results
import std/options
type HalfBtcResponse* = object
  error* : RpcErrorCode
  errorMessage* : string
type E = Result[BTCResponse, BTCResponse]
let client* = initBTCClient("http://127.0.0.1:38332/", "user", "7wFULRLmjxXSH1kqUSB2NLR3MrsYCc8l0GWP_6nccug")
when isMainModule:
  let tb1 = "tb1qds07ugl6ssw8zsefgdg9hxmwfqcn5c735"
  print listreceivedbyaddress(client)

proc createGroupTransaction*(outputs : Table[string, float]) : Result[BTCResponse, BTCResponse] =
  ##todo make more connected to the config table
  let addressSendTo = outputs.keys.toSeq()

  let sendingOptions = %* {"add_to_wallet" : false, "subtract_fee_from_outputs" : addressSendTo}

  let result = send(client,outputs, some(uint(6)), options = sendingOptions)
  let rawHex = result.resultObject["hex"].getStr()
  let estimate = estimateSmartFee(client, uint 6, some(Economical)).resultObject["feerate"].getFloat()
  let funded = fundrawtransaction(client, rawHex, %* {"feeRate" : estimate})
  if funded.errorCode != RpcNoError:
    return E.err funded
  else:
    E.ok(funded)

proc createSingleTransaction*(address : string, output : float, confTarget : uint) : Result[BTCResponse, BTCResponse] =
  echo output
  let outputs = {address : output}.toTable()
  let feeTaker = %* [0]
  let sendingOptions = %* {"add_to_wallet" : false}
  let result = send(client, outputs, some(confTarget), options = sendingOptions)
  let rawHex = result.resultObject["hex"].getStr()

  let estimate = estimateSmartFee(client, uint 6, some(Economical)).resultObject["feerate"].getFloat()

  let funded = fundrawtransaction(client, rawHex, %* {"feeRate" : estimate, "subtractFeeFromOutputs" : feeTaker})
  if funded.errorCode != RpcNoError:
    return E.err funded
  else:
    E.ok(funded)
