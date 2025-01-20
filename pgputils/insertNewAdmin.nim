import ../lib/postgresssy
import std/cmdline
import ../apiimpl
let db = makeNewDbConn()

let params =  commandLineParams()
let username = params[0]
let displayName = params[1]
let password = params[2]
let email = params[3]
let pgpPubKey = params[4]
let signupAttempt = signUp(db, username, displayName,  password, email, isAdmin = true, pgpKey = pgpPubKey)
echo signupAttempt
