<script>
  import { spa } from '@app/lib/store';
  import { changePage } from '@app/lib/consts';
  export let href = '';
</script>

<a
  on:click={(event) => {
    if ($spa) {
      event.preventDefault();
      changePage(href);
    }
  }}
  {href}
>
  <slot />
</a>

<style>
  a {
    all: inherit;
  }
</style>
