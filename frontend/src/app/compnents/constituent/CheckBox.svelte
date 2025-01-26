<script>
  export let checkBoxLabel;
  export let checked = false;
  let color = 'red';
  function doThing() {
    checked = !checked;
  }
  // $: document.documentElement.style.setProperty('--color', color);
</script>

<button on:click={() => doThing()} class="checkbox-container {checked ? 'selected' : ''}">
  <input {...$$restProps} bind:value={checked} {checked} name={checkBoxLabel} type="checkbox" />

  <div class="checkbox-label-container">
    <label for={checkBoxLabel}>{checkBoxLabel}</label>
  </div>
</button>

<style>
  .checkbox-container {
    margin-top: 0.4rem;
    width: 100%;
    display: flex;
    flex-direction: row;
    align-items: center;
    justify-content: left;
    vertical-align: middle;
    border: 1px solid black;
    padding-left: 0.2em;
    transition: border, 50ms;
    text-overflow: ellipsis;
    height: 30px;
  }
  .checkbox-container.selected {
    border: 1px solid red;
  }
  .checkbox-label-container {
    display: flex;
    justify-content: center;
    vertical-align: middle;
    text-overflow: ellipsis;
    overflow: scroll;
    text-align: left;
  }
  label {
    font-size: 100%;
  }
  input {
    all: initial;
    width: 11px;
    height: 11px;
    border-top: 50%;
    margin-right: 5px;
    border-radius: 35%;
    outline: none; /* Remove the outline */
    box-shadow: none; /* Remove the box shadow that appears on focus */
  }
</style>
