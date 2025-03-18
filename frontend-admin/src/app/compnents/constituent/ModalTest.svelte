<script>
  import { fade, fly, scale } from 'svelte/transition';
  import { scroll } from '../../lib/store';
  import { cubicOut, elasticOut } from 'svelte/easing';

  export let showModal = false;
  function run() {
    if (showModal == false) {
      scroll.set({ set: true });
    } else {
      scroll.set({ set: false });
    }
  }
  $: showModal, run();
</script>

{#if showModal}
  <div
    in:scale={{ duration: 200 }}
    out:fade={{ delay: 50, duration: 150, easing: cubicOut }}
    id="content"
  >
    <slot></slot>
  </div>
  <button
    in:fly
    on:click={() => {
      console.log('meow');
      showModal = false;
    }}
    id="modal"
  >
    !
  </button>
{/if}

<style>
  #content {
    transform: translate(-50%, -50%);
    z-index: 1000;
    position: fixed;
    top: 50%;
    left: 50%;
    background: white;
  }
  #modal {
    all: initial;
    z-index: 950;
    top: 0;
    left: 0;
    position: fixed;
    background: black;
    height: 100%;
    width: 100%;
    opacity: 0.9;
  }
</style>
