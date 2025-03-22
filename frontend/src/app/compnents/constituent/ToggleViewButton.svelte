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
  <div style=" text-align: center; display: inline-block; vertical-align: middle;">
    <icon class={show ? 'on' : 'off'} id="arrow">play_arrow</icon>
  </div>
</button>
<div id="content">
  {#if show}
    <slot></slot>
  {/if}
</div>

<style>
  #content {
    padding: 5px;
  }
  #container {
    background: inherit;
    border: inherit;
    text-align: left;
    display: flex;
    user-select: none;
    flex-direction: row;
    padding: 5px;
  }
  #arrow {
    width: 1ch;
    height: 100%;
    font-size: 2ch;
    transform: rotate(90deg);
    margin-left: 10px;
    transition: transform 200ms ease-out;
    transform-origin: 50% 50%;
    vertical-align: middle;
    text-align: center;
  }
  #arrow.off {
    transform: rotate(0deg) translateY(10%);
  }
</style>
