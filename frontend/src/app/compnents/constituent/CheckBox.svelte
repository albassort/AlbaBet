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
  <div id="internal">
    <input {...$$restProps} bind:value={checked} {checked} name={checkBoxLabel} type="checkbox" />

    <div class="checkbox-label-container">
      <label for={checkBoxLabel}>{checkBoxLabel}</label>
    </div>
  </div>
</button>

<style>
  #internal {
    all: inherit;
    border: initial;
  }
  .checkbox-container {
    padding: 0;
    width: 100%;
    display: flex;
    flex-direction: row;
    align-items: center;
    justify-content: left;
    vertical-align: middle;
    border: 1px solid black;
    transition: border, 50ms;
    text-overflow: ellipsis;
    height: 100%;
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

    margin-left: 0.2em;
  }
  label {
    all: inherit;
  }
  input {
    padding-left: 40px;
    all: initial;
    width: 15px;
    height: 15px;
    border-top: 50%;
    margin-right: 5px;
    border-radius: 35%;
    outline: none;
    box-shadow: none;
  }
</style>
