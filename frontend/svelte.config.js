import { vitePreprocess } from '@sveltejs/vite-plugin-svelte';

import sveltePreprocess from 'svelte-preprocess';
//import adapter from '@sveltejs/adapter-static';
import adapterNode from '@sveltejs/adapter-node';
export default {
  kit: {
    adapter: adapterNode(),  // You can change this adapter depending on your hosting platform
  },
  preprocess: sveltePreprocess(),
};
;
