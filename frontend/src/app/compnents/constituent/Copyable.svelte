<script>
  import { FileCopyAltSolid, CheckOutline } from 'flowbite-svelte-icons';
  import { fade } from 'svelte/transition';
  export let text;
  export let maxLength = -1;

  let showCopy = true;
  function sleep(ms) {
    return new Promise((resolve) => setTimeout(resolve, ms));
  }
  async function copy() {
    navigator.clipboard.writeText(text);
    showCopy = false;
    await sleep(1500);
    showCopy = true;
  }
  function truncate() {
    if (maxLength > 0 && text.length > maxLength) {
      let side = Math.floor(maxLength / 2);
      return `${text.slice(0, side)}...${text.slice(text.length - side, text.length)}`;
    } else {
      return text;
    }
  }
</script>

<div role="presentation" on:click={() => copy()} id="container">
  <div id="icon">
    {#if showCopy}
      <FileCopyAltSolid />
    {:else}
      <CheckOutline color="var(--GreenTone1)" />
    {/if}
  </div>
  <br />
  <copyable>{truncate(text)}</copyable>
</div>

<style>
  :global(#icon svg) {
    stroke-dasharray: 400;
    stroke-dashoffset: 400;
    animation: draw 3s ease forwards;
  }

  @keyframes draw {
    to {
      stroke-dashoffset: 0;
    }
  }
  #icon {
    min-height: 1.3rem;
    min-width: 1.3rem;
  }
  #container {
    all: initial;
    color: var(--TextColor);
    height: 20px;
    background-color: var(--HighlightTone2);
    overflow-x: hidden;
    overflow-y: hidden;

    display: flex;
  }
  #container:hover {
    cursor: grabbing;
  }
  copyable {
    font-size: inherit;
  }
</style>
