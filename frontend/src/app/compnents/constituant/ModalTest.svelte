<script>
  import { scroll } from '../lib/store';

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
  <div id="content">
    <slot></slot>
  </div>
  <button
    on:click={() => {
      console.log(showModal);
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
    height: 200px;
    width: 200px;
    background: white;
  }
  #modal {
    all: initial;
    z-index: 999;
    top: 0;
    left: 0;
    position: fixed;
    background: black;
    height: 100%;
    width: 100%;
    opacity: 0.9;
  }
</style>
