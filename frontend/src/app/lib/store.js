import { writable } from 'svelte/store';
export const user = writable({ set: false, userData: [] });
export const scroll = writable({ set: true });
export const cacheData = writable();
export const page = writable();
