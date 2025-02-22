import puppy
import pretty
import brotli

let headers = @[
    ("Host", "www.hltv.org"),
    ("User-Agent", "Mozilla/5.0 (X11; Ubuntu; Linux x86_64; rv:135.0) Gecko/20100101 Firefox/135.0"),
    ("Accept", "text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8"),
    ("Accept-Language", "en-US,en;q=0.5"),
    ("Connection", "keep-alive"),
    ("Cookie", "MatchFilter={\"active\":false,\"live\":false,\"stars\":1,\"lan\":false,\"teams\":[]}; CookieConsent={stamp:'Lwiz2vMixwfVpQ2tSElgVanrFrO9F2eHSLUF23Fo0kbuNvh4vRzm3g==',necessary:true,preferences:true,statistics:true,marketing:true,method:'explicit',ver:1,utc:1740031514043,region:'us-36'}; cf_clearance=EOVsGtW7SnDLRmezwuXfQkiem2bDG2e3D2xvSDrFE5E-1740043575-1.2.1.1-YFzd3IAQ7kImRDjieaifCVvYjAEzOQHPrQI2z4ZoZldVW1zWUjKBixhEn2u8GOu_vF2mRvEzHoqzI68NJfdPX6F20O8HOtxyFLC.ckIDZAqVbbHow0LWuPRLFwR0kLVGOl6tbl5DzjwHR0HOd5zkF2aavtZdyYOIelUNnaNCxyxW9_AxdjQBVhEjpNS_CdM4KH8_TaYBkcrrdx8J3kKfipuBr8QMjWkD1b..jJEq4blm1ICCjBFw0H57zvCTDKKxdSx2d2bNXpb4vQ7tMSXHAl6MxLGGVXgQmEovtBvEU2M; __cf_bm=NlqtU11IIWgIre1EbN5.S0l_YOG9GPW.IiUYLUEN2DM-1740043573-1.0.1.1-5XAyZP6u7HDLUOmp7NEI6t0AK5ilhQBKI10mKGb_cabpD8AGNUE39RR_v86vAkjZrZXNwgEen.t6wFaVmO7k7A"),
    ("Upgrade-Insecure-Requests", "1"),
    ("Sec-Fetch-Dest", "document"),
    ("Sec-Fetch-Mode", "navigate"),
    ("Sec-Fetch-Site", "none"),
    ("Sec-Fetch-User", "?1"),
    ("Priority", "u=0, i"),
    ("Accept-Encoding", "br"),
    ("TE", "trailers")
]

let body = get("https://www.hltv.org/events#tab-ALL", headers).body
let decompressed = decompressBrotli(body)
echo decompressed
