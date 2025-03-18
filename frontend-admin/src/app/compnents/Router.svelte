<script>
  import { onMount } from 'svelte';
  import { page } from '../lib/store';
  import { fade } from 'svelte/transition';
  import { changePage, parsePath } from '@app/lib/consts';
  import A from './constituent/A.svelte';
  export let routes = {}; // Assume routes is passed as an object
  let namesLowerCase = {};
  let currentPath = changePage(window.location.pathname);
  Object.keys(routes).forEach((upperPath) => {
    let result = parsePath(upperPath);
    namesLowerCase[result] = upperPath;
  });
  console.log(namesLowerCase);
  console.log(routes);
  page.subscribe((path) => {
    if (path != undefined) {
      console.log(path);
      let normalizedPath = parsePath(path);
      if (!(normalizedPath in namesLowerCase)) {
        console.log('unknown path, change path', path);
        currentPath = '/';
      } else {
        currentPath = namesLowerCase[normalizedPath];
      }
    }
  });
  $: currentPath, console.log(currentPath);
</script>

{#if currentPath in routes}
  <div>
    <svelte:component this={routes[currentPath]} {...$$restProps} />
  </div>
{:else}
  {#each Object.keys(routes) as route}
    <A href={route}><button>{route}</button></A>
  {/each}
{/if}
