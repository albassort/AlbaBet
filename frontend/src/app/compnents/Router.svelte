<script>
  import { onMount } from 'svelte';
  import { page } from '../lib/store';
  export let routes = {}; // Assume routes is passed as an object
  let currentPath = document.location.pathname;
  page.subscribe((x) => {
    currentPath = x;
  });
  $: currentPath, console.log(currentPath);
</script>

{#each Object.entries(routes) as [path, Route]}
  {#if currentPath === path}
    <svelte:component this={Route} {...$$restProps} />
  {/if}
{/each}
