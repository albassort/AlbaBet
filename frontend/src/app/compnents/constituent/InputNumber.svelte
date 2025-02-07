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

<div class="input-wrapper">
  <label class={value ? 'label-shown' : ''} for={placeholder}>{placeholder}</label>
  <input
    on:keypress={(event) => see(event)}
    {min}
    {max}
    bind:value
    type="number"
    name={placeholder}
    {placeholder}
  />
</div>

<style>
  .input-wrapper {
    display: flex;
    flex-direction: column;
    border: 1px solid black;
    width: 100%;
    height: 3rem;
    justify-content: center;
    text-align: left;
    border-radius: 8px;
  }
  .input-wrapper label {
    margin-left: 0.5rem;

    font-size: 0px;
    height: 0%;
    visibility: hidden;
    transition: height, font-size, visibility, 75ms;
    transition: margin-left, 150ms;
  }
  .input-wrapper label.label-shown {
    font-size: 12px;
    margin-bottom: 0.3rem;
    margin-left: 0.5rem;
    height: 30%;
    visibility: visible;
  }

  .input-wrapper input {
    all: unset;
    font-size: 20px;

    padding-left: 0.5rem;
  }
</style>
