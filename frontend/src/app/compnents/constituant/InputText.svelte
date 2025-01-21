<script>
  export let placeholder;
  function see() {}
  export let disabled = false;
  export let text = '';
</script>

<div id={disabled ? 'disabled' : ''} class="input-wrapper">
  <label class={text.length != 0 ? 'label-shown' : ''} for={placeholder}>{placeholder}</label>
  {#if disabled}
    <input
      {...$$restProps}
      class="disabled"
      disabled
      on:input={see}
      bind:value={text}
      type="text"
      name={placeholder}
      {placeholder}
    />
  {:else}
    <input {...$$restProps} on:input={see} bind:value={text} name={placeholder} {placeholder} />
  {/if}
</div>

<style>
  .input-wrapper {
    display: flex;
    flex-direction: column;
    border: 1px solid black;
    height: 2rem;
    justify-content: center;
    border-radius: 8px;
    border-radius: 8px;
  }
  .input-wrapper label {
    margin-left: 0.3rem;

    font-size: 0px;
    height: 0%;
    visibility: hidden;
    transition: height, font-size, visibility, 75ms;
    transition: margin-left, 150ms;
  }
  .input-wrapper label.label-shown {
    font-size: 9px;
    margin-bottom: 0.15rem;

    margin-left: 0.3rem;

    height: 30%;
    visibility: visible;
  }

  .input-wrapper input {
    height: 33%;
    all: unset;
    margin-left: 0.3rem;
  }
  #disabled {
    background-color: lightgray;
  }
  #disabled:hover {
    background-color: lightgray;
    cursor: not-allowed;
  }
</style>
