<script>
  export let placeholder;
  export let value = '';
</script>

<fieldset class="input-wrapper">
  <legend class={value ? 'label-shown' : 'not-shown'}>{placeholder}</legend>
  <input
    class={value ? 'label-shown' : 'not-shown'}
    {...$$restProps}
    bind:value
    name={placeholder}
    {placeholder}
  />
</fieldset>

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
    outline: 2px solid var(--HighlightTone1);
    padding-bottom: 0px;
    padding-right: 0px;
    padding-left: 0px;
    padding-top: 0px;
    margin-right: 0px;

    margin-left: 0px;
    color: var(--TextColor);
  }

  .input-wrapper legend {
    margin-left: 0.8em;
    white-space: nowrap;
    font-size: 0px;
    height: 0%;
    visibility: hidden;
    transition: height, font-size, visibility, 75ms;
    margin-bottom: 15px;
    transition: margin-left, 150ms;
  }
  .input-wrapper legend.label-shown {
    font-size: 12px;
    visibility: visible;
    width: fit-content;
    background-color: transparent;
  }

  .input-wrapper input.not-shown {
    padding-bottom: 11px;
  }
  .input-wrapper input {
    all: unset;
    font-size: 20px;
    padding-left: 0.5rem;
    width: 100%;
    margin-bottom: 5px;
  }
  .input-wrapper input::-webkit-outer-spin-button,
  .input-wrapper input::-webkit-inner-spin-button {
    -webkit-appearance: none;
    margin: 0;
  }

  .input-wrapper input {
    -moz-appearance: textfield;
  }
</style>
