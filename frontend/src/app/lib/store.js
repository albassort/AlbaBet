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

import { callAPIGet, callAPIPost, setToken } from './consts';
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
let local = tryParse(localCache)
let meta = tryParse(metaCache)

console.log("!!!!!!!!!!!!!!!!!!!!!!!!!!!!")
if (userData && userData.set == true) {
  console.log(userData)
  user.set({ set: true, userInfo: userData })
  void callAPIGet('userinfo', null, userData.token).then((userInfo) => {
    if (userInfo) {
      cached.userInfo = userInfo.body;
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
