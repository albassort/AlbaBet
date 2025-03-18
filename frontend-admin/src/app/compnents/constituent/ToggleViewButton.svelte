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
    width: 24px;
    height: 24px;
    transform: rotate(90deg);
    transition: transform 200ms ease-out;
    transform-origin: 50% 50%;
    text-align: end;
    vertical-align: bottom;
  }
  #arrow.off {
    transform: rotate(0deg) translateY(25%);
  }
</style>
