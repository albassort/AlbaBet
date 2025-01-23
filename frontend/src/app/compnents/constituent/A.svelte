<script>
  import { changePage } from '@app/lib/consts';
  export let href = '';
</script>

<div
  on:click={() => {
    changePage(href);
  }}
>
  <slot></slot>
</div>

<style>
  div {
    all: inherit;
  }
  div:hover {
    cursor: grabbing;
  }
</style>
