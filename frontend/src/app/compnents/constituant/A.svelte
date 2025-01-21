<script>
  import { page } from '../../lib/store';
  export let href = '';
</script>

<button
  on:click={() => {
    page.set(href);
  }}
>
  <slot></slot>
</button>

<style>
  button {
    all: inherit;
  }
  button:hover {
    cursor: grabbing;
  }
</style>
