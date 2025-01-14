<script>
  import { FileCopyAltSolid } from 'flowbite-svelte-icons';
  export let text;
  function copy() {
    navigator.clipboard.writeText(text);
  }
</script>

<div role="presentation" on:click={() => copy()} id="container">
  <div id="icon">
    <FileCopyAltSolid />
  </div>
  <br />
  <copyable>{text}</copyable>
</div>

<style>
  #icon {
    min-height: 1.3rem;
    min-width: 1.3rem;
  }
  #container {
    all: initial;
    height: 20px;
    background-color: #dbdbdb;
    overflow-x: scroll;
    overflow-y: hidden;

    display: flex;
  }
  #container:hover {
    cursor: grabbing;
  }
</style>
