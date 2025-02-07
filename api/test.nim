import db_connector/db_sqlite
import os
import random
randomize()
let test = open(":memory:", "", "", "")
let write = createShared(DbConn, sizeof(DbConn))
let read = createShared(DbConn, sizeof(DbConn))
write[] = deepCopy(test)
read[] = deepCopy(test)
write[].exec(sql"create table test(a int)")
proc testThread() {.thread, gcsafe.} =
  while true:
    echo write[].getALlRows(sql"select * from test;")
    write[].exec(sql"insert into test VALUES(?)", rand(0 .. 20))
var t1 : Thread[void]
var t2 : Thread[void]
createThread(t1, testThread)
createThread(t2, testThread)
joinThread(t1)
