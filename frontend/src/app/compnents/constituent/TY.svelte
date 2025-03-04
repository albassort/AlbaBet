<script>
  import Twitch from './Twitch.svelte';
  import Youtube from './Youtube.svelte';

  export let bet;
</script>

{#if bet.isInfluencer}
  {#each Object.entries(bet.influencerLinks || {}) as link}
    {#if link[0] == 'youtube'}
      <a href={link[1]}>
        <Youtube />
      </a>
    {:else if link[0] == 'twitch'}
      <a href={link[1]}>
        <Twitch />
      </a>
    {/if}
  {/each}
{/if}
