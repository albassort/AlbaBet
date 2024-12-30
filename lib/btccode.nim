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
#when isMainModule:
 # let tb1 = "tb1qds07ugl6ssw8zsefgdg9hxmwfqcn5c735"
  #print listreceivedbyaddress(client)

proc createGroupTransaction*(client : BTCClient, outputs : Table[string, float]) : Result[BTCResponse, BTCResponse] =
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

proc createSingleTransaction*(client : BTCClient, address : string, output : float, confTarget : uint) : Result[BTCResponse, BTCResponse] =
  let outputs = {address : output}.toTable()
  echo outputs

  let feeTaker = %* [0]
  var result : BTCResponse
  var estimate = 0.0
  when defined(regTest):
    echo "ITS DEFINED"
    let sendingOptions = %* {"add_to_wallet" : false}
    result = send(client,outputs, options = sendingOptions, feeRate = some(1.0))
    estimate = 0.00001000
  else:
    let sendingOptions = %* {"add_to_wallet" : false}
    result = send(client, outputs, some(uint(6)), options = sendingOptions)
    estimate = estimateSmartFee(client, uint 6, some(Economical)).resultObject["feerate"].getFloat()

  let rawHex = result.resultObject["hex"].getStr()
  let funded = fundrawtransaction(client, rawHex, %* {"feeRate" : estimate, "subtractFeeFromOutputs" : feeTaker})
  if funded.errorCode != RpcNoError:
    return E.err funded
  else:
    E.ok(funded)
