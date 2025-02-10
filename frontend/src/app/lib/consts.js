export const mainHeight = 85;
import { events, stream } from 'fetch-event-stream';
let api = 'http://localhost:7070';
import { cacheData, user, page } from './store.js';
import { get, writable } from 'svelte/store';

let styles = {
  main: {
    BackTone0: '#000720',

    HighlightTone0: '#001240',
    BackTone1: '#0C1C3F',
    HighlightTone1: '#3A3E50',
    BackTone2: '#1F2B46',
    BackTone3: '#273F6C',
    HighlightTone2: '#384F7D',
    SpacerTone: '#051D4A',
    BorderToneDark: '#000000',
    TextColor: '#FFFFFF',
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

export function changePage(href) {
  console.log('!!!!', href);

  if (href != window.location.pathname) {
    history.pushState('', null, href);
  }
  page.set(window.location.pathname);
}

export function logOut() {
  cacheData.set({ set: false });
  user.set({ set: false });
}
export async function callAPI(endPoint, params = null, showPopup, test = false) {
  let token;
  let cache = get(cacheData);
  console.log(cache);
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

  let fetchResult = await fetch(location, params);
  let code = fetchResult.status;
  if (code == 418) {
    logOut();
    return;
  }

  if (fetchResult.ok) {
    showPopup(true, 'Api Call successful');
    if (test) {
      return await fetchResult.text();
    }
    return await fetchResult.json();
  } else {
    let body = await fetchResult.text();
    showPopup(false, `Api Call not successful ${code}->${body}`);
    return null;
  }
}

export async function callAPIPost(endPoint, obj, showPopup, test = false) {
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
//waits for cache to come online
