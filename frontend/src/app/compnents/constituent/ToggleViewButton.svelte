<script>
  import { useTooltip, callAPIGet, changePage, sleep, getApiPath } from '@app/lib/consts';
  export let show = true;
  export let autoClose = false;
</script>

<button
  on:focusout={async () => {
    if (autoClose) {
      await sleep(100);
      show = false;
    }
  }}
  on:click={() => (show = !show)}
  id="container"
>
  <slot name="title" />
  <icon class={show ? 'on' : 'off'} id="arrow">play_arrow</icon>
</button>
<div id="content">
  {#if show}
    <slot></slot>
  {/if}
</div>

<style>
  #content {
  }
  #container {
    background: inherit;
    border: inherit;
    text-align: left;
    display: flex;
    width: 100%;
    user-select: none;
    flex-direction: row;
    justify-content: space-between;
  }
  #arrow {
    margin-left: auto;
    transform: rotate(90deg);
    transition: transform 200ms ease-out;
  }
  #arrow.off {
    transform: rotate(0deg);
  }
</style>
