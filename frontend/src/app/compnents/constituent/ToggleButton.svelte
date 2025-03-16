<script>
  import { fade, fly, scale, slide } from 'svelte/transition';
  import { CheckOutline } from 'flowbite-svelte-icons';
  import { useTooltip } from '@app/lib/consts';
  export let toggle = false;
  export let onClick = () => {
    toggle = !toggle;
  };
</script>

<button in:scale={{ delay: 200 }} class={toggle ? 'on' : 'off'} on:click={onClick}>
  <div style="display:flex; justify-content:center;">
    {#if toggle}
      <div in:fly id="show-check">
        <CheckOutline />
      </div>
    {/if}
    <p4 id="label"><slot /> </p4>
  </div>
</button>

<style>
  #show-check {
    margin-top: auto;
    margin-bottom: auto;
    width: 10px;
    display: flex;
    justify-content: center;
    margin-right: 2%;
  }
  button.on {
    background-image: linear-gradient(
      to right,
      var(--HighlightTone2Compliment2),
      var(--p),
      var(--HighlightTone2Compliment2Highlight)
    );
  }
  button {
    display: flex;
    user-select: none;
    justify-content: center;
    text-align: center;
    padding: 0px;
    height: 25px;
    max-width: 200px;
    font-size: 11px;
    border-radius: 6px;
    border: 0px solid black;
    --p: 100%;

    box-sizing: border-box;
    background-image: linear-gradient(
      to right,
      var(--HighlightTone2),
      var(--p),
      var(--HighlightTone1)
    );

    transition: --p 100ms;
  }

  button:hover {
    --p: 0%;
  }
  .toggle-buttons button * {
    margin-top: auto;
    margin-bottom: auto;
  }
  #label {
    text-overflow: ellipsis;
    overflow: hidden;
    white-space: nowrap;
    text-align: center;
    vertical-align: center;
    height: fit-content;
    margin-bottom: auto;
    margin-top: auto;

    max-width: 200px;
  }
</style>
