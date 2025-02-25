import json
import strutils
import jsony
import tables
type HttpDumpResponse = object
  headers: Table[string, string]
  body: string
  url: string
type PageDump  = object
  status : int
  html : string
  responses : Table[string, HttpDumpResponse]
let file = fromJson(readFile("./wrapper.json")).to(JsonNode)
for key, val in file["responses"].pairs:
  let headers = val["headers"]
  if "content-type" in headers:
    if headers["content-type"].getStr().contains("image"):
      echo headers
