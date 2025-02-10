import { writable } from 'svelte/store';
export const user = writable({ set: false, userInfo: [] });
export const scroll = writable({ set: true });
export const cacheData = writable();
export const betMeta = writable();
export const page = writable();
export const spa = writable(true);
export const popupStore = writable();
