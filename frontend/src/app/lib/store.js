import { writable, get } from 'svelte/store';
export const user = writable({ set: false, userInfo: [] });
export const scroll = writable({ set: true });
export const cacheData = writable();
export const betMeta = writable();
export const page = writable();
export const spa = writable(true);
export const popupStore = writable();
export const loginSignupStore = writable();
export const betLocalStore = writable(null);
export const tooltip = writable({
  show: false,
  x: 0,
  y: 0,
  label: ""
})

import { callAPIGet, callAPIPost, logOut, newEventStreamsFetch, setToken } from './consts';
import { P } from 'flowbite-svelte';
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
let userCache = localStorage.getItem('cache');
let localCache = localStorage.getItem('localCache');
let metaCache = localStorage.getItem('metaCache');

let userData = tryParse(userCache)
userData["set"] = true
let local = tryParse(localCache)
let meta = tryParse(metaCache)

console.log(meta)

if (!userData.userInfo) {
  userData = null;
  logOut()
  userData = null
}
console.log(userData)
if (userData) {
  console.log("OH GOD")
  console.log(userData)
  user.set({ set: true, userInfo: userData.userInfo })
  cacheData.set(userData)
  void callAPIGet('userinfo', null, userData.token).then((userInfo) => {
    console.log(userInfo)
    if (userInfo) {
      let cached = { token: userData.token }
      cached.userInfo = userInfo.body;
      cached.set = true
      cacheData.set(cached);
      user.set({ set: true, userInfo: userInfo.body });

      void newEventStreamsFetch(
        '/userevents',
        {
          method: 'GET',
          headers: {},
        },
        (obj) => {
          user.set({ set: true, userInfo: obj });
        },
      );
      if (cached.set == false) {
        return;
      }
    }
  });
}
else {
  user.set({ set: false, userInfo: null })

}

if (local != null) {
  betLocalStore.set(local)
}
else {
  betLocalStore.set({})
}

betLocalStore.subscribe(x => {
  if (x) {
    localStorage.setItem('localCache', JSON.stringify(x));
  }
})
console.log(meta)
betMeta.subscribe((x) => {
  if (x) {
    localStorage.setItem('metaCache', JSON.stringify(x));
  }
})
