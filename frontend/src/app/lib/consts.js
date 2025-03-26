export const mainHeight = 85;
import { events, stream } from 'fetch-event-stream';
let api = 'http://localhost:7070';
import { cacheData, user, page, popupStore, tooltip } from './store.js';
import { get, writable } from 'svelte/store';

let styles = {
  main: {
    BackTone0: '#000720',
    BackToneSpecial: '#000b05',
    HighlightTone0: '#001240',
    BackTone1: '#0C1C3F',
    HighlightTone1: '#3A3E50',
    BackTone3: '#273F6C',

    BackTone2: '#1F2B46',
    HighlightTone2: '#384F7D',
    HighlightTone2Compliment1: '#38755e',
    HighlightTone2Compliment1Highlight:
      '#387C9e',
    HighlightTone2Compliment2: '#4b3875',
    HighlightTone2Compliment2Highlight:
      '#4b1652',

    HighlightTone3: '#994f7d',
    SpacerTone: '#051D4A',
    BorderToneDark: '#000000',
    TextColor: '#FFFFFF',
    PlaceHolderTone: '#BBBBBB',
    GreenTone1: '#00FF00',
  },
};

export let style = styles.main;

export function openEventSource(path) {
  let cache = get(cacheData);
  if (cache === undefined) {
    return new EventSource(api + '/' + path);
  } else {
    let token = cache.token;

    return new EventSource(api + '/' + path, {
      headers: {
        Authorization: 'Bearer' + token,
      },
    });
  }
}
export function getApiPath() {
  return api;
}
export function parsePath(path) {
  if (path === undefined || path === null || path.length == 0) {
    return '/';
  }
  let result = path.toLowerCase();
  if (result[path.length - 1] != '/') {
    result += '/';
  }
  return result;
}

export function sleep(ms) {
  return new Promise((resolve) => setTimeout(resolve, ms));
}

export function changePage(href, reload) {
  console.log('!!!!', href);

  if (href != window.location.pathname) {
    history.pushState('', null, href);
    if (reload) {

      window.location.reload()
    }
  }
  page.set(window.location.pathname);
  document.body.scrollTop = document.documentElement.scrollTop = 0;
}

export function logOut() {
  cacheData.set({ set: false });
  user.set({ set: false });
}
export async function callAPI(endPoint, params = null, showPopup, test = false) {
  let token;
  console.log("YAY WE DOING")
  let cache = get(cacheData);
  console.log(cache)
  if (cache !== undefined && cache.set == true) {
    if (params != null) {
      if ('headers' in params) {
        params.headers['Authorization'] = `Bearer ${cache.token}`;
      } else {
        params.headers = {
          Authorization: `Bearer ${cache.token}`,
        };
      }
    }
  }

  let location = `${api}/${endPoint}`;

  console.log(location)
  let fetchResult = await fetch(location, params);
  let code = fetchResult.status;
  console.log(code)
  if (code == 418) {
    logOut();
    return;
  }

  if (fetchResult.ok) {
    //get(popupStore)(true, 'Api Call successful');
    return await fetchResult.json()
  } else {
    let body = await fetchResult.text();
    //get(popupStore)(false, `Api Call not successful ${code}->${body}`);
    return body;
  }
}

export async function callAPIPost(endPoint, obj, showPopup, test = false) {
  console.log("post")
  return callAPI(
    endPoint,
    {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        //   Authorization: `Bearer ${token}`,
      },
      body: JSON.stringify(obj),
    },
    showPopup,
    test,
  );
}

export async function callAPIGet(endPoint, showPopup) {
  return callAPI(
    endPoint,
    {
      method: 'GET',
      // headers: {
      // Authorization: `Bearer ${token}`,
      //},
    },
    showPopup,
  );
}

export async function newEventStreamsFetch(endPoint, options, callback, abort) {
  let cache = get(cacheData);

  if (!cache) {
    while (!cache) {
      cache = get(userData);
      await sleep(1)
    }
  }
  let token;
  if (cache !== undefined) {
    token = cache.token;
  }
  if (token !== undefined) {
    if ('headers' in options) {
      options.headers.Authorization = `Bearer ${token}`;
    } else {
      options.headers = {
        Authorization: `Bearer ${token}`,
      };
    }
  }

  let events = await stream(getApiPath() + endPoint, options);

  for await (let event of events) {
    console.log(event.data);
    let data = JSON.parse(event.data);
    console.log(data);
    callback(data);
  }
}

export async function setToken(token) {
  let newCache = {};
  newCache.set = true;
  newCache.token = token;
  cacheData.set(newCache);
  document.cookie = `auth=${token}; Path=/;`;
  console.log('SET!!!!!!!!!!' + document.cookie);

  let userInfo = await callAPIGet('userinfo', null, token);
  if (userInfo == null) {
    return;
  }

  newCache.userInfo = userInfo.body;
  console.log(newCache);
  cacheData.set(newCache);
  user.set({ set: true, userInfo: userInfo.body });
}

//waits for cache to come online
export async function login(loginRequest) {
  let result = await callAPIPost('login', loginRequest);
  if (result == null) {
    return;
  }
  let token = result.body.token;
  setToken(token);
}

export function formatImageUrl(url) {

  url = url.replace(/"/g, "")
  console.log(url)
  return api + "/cdn?type=url&val=" + url
}


export function useTooltip(element, str) {
  let state = {
    show: false,
    x: 0,
    y: 0,
    label: str
  }
  let mouseLeft = false;
  let attempt = 0;
  element.addEventListener('mouseover', async (event) => {
    console.log("enter")
    mouseLeft = false;

    state.x = 0; state.y = 0
    state.show = false;
    tooltip.set(state)
    attempt += 1;
    let currentAttempt = structuredClone(attempt);
    await sleep(700);

    if (get(tooltip).show || mouseLeft) {
      // console.log('mouseleft', mouseLeft);
      //
      //
      state.x = 0; state.y = 0
      state.show = false;
      tooltip.set(state)
      return;
    }
    if (currentAttempt != attempt) {
      return;
    }

    state.label = str
    state.show = true;
    tooltip.set(state)
  });

  element.addEventListener('mouseleave', async () => {
    state.x = 0; state.y = 0
    state.show = false
    tooltip.set(state)
  });

  element.addEventListener('mouseout', async () => {
    state.x = 0; state.y = 0
    state.show = false
    tooltip.set(state)
    mouseLeft = true;
  });

  element.addEventListener('mousemove', async (event) => {
    // console.log(event);
    state.y = event.pageY - 50;
    state.x = event.pageX - 20;
    tooltip.set(state)
  });
}

export function formatTime(time) {
  var date = new Date(time * 1000);
  return date.toLocaleString();
}

