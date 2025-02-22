<script>
  let show = true;
</script>

<button on:click={() => (show = !show)} id="container">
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
    margin-top: 1vw;
  }
  #container {
    background: inherit;
    border: inherit;
    text-align: left;
    display: flex;
  }
  #arrow {
    margin-left: auto;
    margin-top: auto;
    margin-left: auto;
    transform: rotate(90deg);
    transition: transform 200ms ease-out;
  }
  #arrow.off {
    transform: rotate(0deg);
  }
</style>
