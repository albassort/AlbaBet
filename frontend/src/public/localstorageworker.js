function tryParse(obj) {
  let payload = null
  if (obj !== null && obj !== undefined && obj !== "undefined") {
    try {
      payload = JSON.parse(obj)
    } catch {
      payload = null
    }
  }
  return payload
}
self.onmessage = (e) => {

  let userCache = localStorage.getItem('cache');
  let localCache = localStorage.getItem('localCache');
  let metaCache = localStorage.getItem('metaCache');

  let user = tryParse(userCache)
  let local = tryParse(localCache)
  let meta = tryParse(metaCache)
  self.postMessage({
    user: user,
    local: local,
    meta: meta
  })
}


