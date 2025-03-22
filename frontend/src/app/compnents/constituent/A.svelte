<script>
  import { spa } from '@app/lib/store';
  import { changePage } from '@app/lib/consts';
  export let refresh = false;
  export let href = '';
  export let callBack = () => {};
</script>

<a
  on:click={(event) => {
    if ($spa && refresh == false) {
      event.preventDefault();
      changePage(href);
      window.scrollTo({ top: 0 });
      callBack();
    }
  }}
  {href}
>
  <slot />
</a>

<style>
  a {
    all: inherit;
    cursor: grab;
    border: none;
    display: inline;
  }
</style>
