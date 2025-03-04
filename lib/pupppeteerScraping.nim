import ../puppeteer/puppeteerWrapper
import strformat
import ../puppeteer/parsers
import db_connector/db_postgres
import strutils
import sets
import net
import jsony
import json
import tables
import std/options
import Results
import checksums/sha1
import ./postgresssy
import sugar 
import sequtils
import times


const goToHltv = PuppeteerRequest(call: GoToPage, url : "https://hltv.org/matches/" )
const dumpRequest = PuppeteerRequest(call: DumpPage, includeNetwork : true)


const click = PuppeteerRequest(call: click, selector : "div.matches-sort-by-toggle:nth-child(2)")

proc scrapeHltv*(db : DbConn, socket : Socket) {.gcsafe.} =

    
    discard requestPuppeteer(socket, goToHltv)
    discard requestPuppeteer(socket, click)

    let dump = requestPuppeteer(socket, dumpRequest).get().to(PageDump)

    let hltvData = parseHltv(dump.html)
    echo hltvData
    var urls : HashSet[string]
    let images = teamToImage(dump, hltvData, urls)
    var leftPage = false
    for playerName, imageData in images.pairs:
      let sum = secureHash(imageData.data)
      db.exec(insertImage, sum, imageData.data, imageData.format, "players-csgo-small/" & playerName  )
    #we need to also scrape the big images. We will only do this if we do not have them in the database

    let bigUrlsRetrieved = db.getAllRows(sql"select VanityUrl from meta.images").map(x=> x[0]).toHashSet()

    proc formatName(a : string) : string = 
      "players-csgo-big/" & a
    var urlsToScrape : HashSet[string]
    let matchesAlreadyScraped = db.getAllRows(sql"""select HltvMatchId from scraping.HltvMatches""").map(x=> parseInt x[0]) 

    db.exec(sql"BEGIN")
    echo hltvData.map(x=> x.matchId)
    for match in hltvData:
      let players = @[match.playerLeft, match.playerRight]
      for player in players:
        if player.isNone():
          continue
        let playerGot = player.get()

        if playerGot.playerImg.contains("placeholder"):
          continue

        if formatName(playerGot.playerName) notin bigUrlsRetrieved:
          urlsToScrape.incl(match.url)

    # Only if the match isn't scraped already and both players are already valid
    #
      if match.matchId in matchesAlreadyScraped:
        continue 

      if players.any(x=> x.isNone()):
        continue

      let leftName = match.playerLeft.get().playerName
      let rightName = match.playerRight.get().playerName
      let matchName = match.matchEventName 
      let title =  &"{leftName} V.S {rightName} at {matchName}"

      let meta = %* {"Game" : "CS2", "Event" : matchName, "Url" : match.url }
      
      let matchId = createNewMatch(db, title, "View match at " & match.url,
                                  @[leftName, rightName], @[formatName(leftName), 
                                  formatName(rightName)], float 5.0, 
                                  int match.timeStart.toUnix(), meta)     
                                  
      db.exec(sql"insert into scraping.hltvMatches(MatchId, HltvMatchId) VALUES(?, ?)", matchId.get(), match.matchId)
    db.exec(sql"COMMIT")

    
    if urlsToScrape.len == 0:
      return
    else:
      leftPage = true

    db.exec(sql"BEGIN")
    for url in urlsToScrape:
      let goto = PuppeteerRequest(call: GoToPage, url : url, waitForNetwork : true) 

      try:
        discard requestPuppeteer(socket, goto)
      except:
        discard
      let pageDump = requestPuppeteer(socket, dumpRequest).get().to(PageDump)
      let images = getHltvBigImage(pageDump.html) 
      echo url
      for (name, imageUrl) in images:
        if imageUrl in pageDump.responses:

          let response = pageDump.responses[imageUrl]
          let format = response.headers["content-type"]
          let data = pageDump.responses[imageUrl].body 
          let sum = secureHash(data)
          db.exec(insertImage, sum, data, format, formatName(name) )

    db.exec(sql"COMMIT")
    if leftPage:
      try:
        discard requestPuppeteer(socket, goToHltv).get()
      except:
        discard
