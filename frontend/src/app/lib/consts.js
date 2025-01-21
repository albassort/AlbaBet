export const mainHeight = 85;
let api = 'http://localhost:7070';
import { cacheData, user } from './store.js';
import { get, writable } from 'svelte/store';
import Router from 'svelte-spa-router';
export async function callAPI(endPoint, params = null, showPopup) {
  let token;
  let cache = get(cacheData);
  if (cache !== undefined && cache.set == true) {
    if (params != null) {
      if ('headers' in params) {
        params.headers['Authorization'] = `Bearer ${token}`;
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
    console.log('KILL MMEEEEEEEE');
    cacheData.set({ set: false });
    user.set({ set: false });
    return;
  }

  if (fetchResult.ok) {
    showPopup(true, 'Api Call successful');
    return await fetchResult.json();
  } else {
    let body = await fetchResult.text();
    showPopup(false, `Api Call not successful ${code}->${body}`);
    return null;
  }
}

export async function callAPIPost(endPoint, obj, showPopup) {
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
