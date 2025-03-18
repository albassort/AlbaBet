<script>
  export let placeholder;
  export let value = '';
  export let min = 0;
  export let max = 100;
  function see(event) {
    if (value == null) {
      value = '';
    }
    let isDigit = /^[0-9]$/.test(event.key); // false
    if (isDigit && 0 > max) {
      value += event.key;
    } else {
      if (isDigit) {
        let soonToBevalue = Number(value + event.key);
        if (max >= soonToBevalue || value == '') {
          value += event.key;
        }
      }
    }
    event.preventDefault();
  }
  function hasStuff() {
    if (value == null) {
      return false;
    }
    if (value.length == 0) {
      return false;
    }
  }
</script>

<fieldset class="input-wrapper">
  <legend class={value ? 'label-shown' : ''}>{placeholder}</legend>
  <input
    on:keypress={(event) => see(event)}
    {min}
    {max}
    bind:value
    type="number"
    name={placeholder}
    {placeholder}
  />
</fieldset>

<style>
  .input-wrapper {
    display: flex;
    flex-direction: column;
    border: 1px solid black;
    width: 90%;
    height: 3rem;
    justify-content: center;
    text-align: left;
    border-radius: 8px;
    border: 1px solid var(--HighlightTone1);
    padding-bottom: 0px;
  }
  .input-wrapper legend {
    margin-left: 0.8em;
    white-space: nowrap;
    font-size: 0px;
    height: 0%;
    visibility: hidden;
    transition: height, font-size, visibility, 75ms;
    transition: margin-left, 150ms;
  }
  .input-wrapper legend.label-shown {
    font-size: 12px;
    visibility: visible;
    width: fit-content;
    background-color: transparent;
  }

  .input-wrapper input {
    all: unset;
    font-size: 20px;

    padding-left: 0.5rem;
    width: 100%;
  }

  /* Chrome, Safari, Edge, Opera */
  input::-webkit-outer-spin-button,
  input::-webkit-inner-spin-button {
    -webkit-appearance: none;
    margin: 0;
  }

  /* Firefox */
  input[type='number'] {
    -moz-appearance: textfield;
  }
</style>
