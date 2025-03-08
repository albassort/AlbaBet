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

    border: 2px solid var(--BackTone2);
    height: 100%;
    justify-content: center;
    border-radius: 8px;
    border-radius: 8px;
    color: var(--TextColor);
    background: var(--BackTone1);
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

    color: var(--TextColor);
    height: 30%;
    visibility: visible;
  }

  .input-wrapper input {
    height: 33%;
    all: unset;
    margin-left: 0.3rem;
  }
  #disabled {
    background-color: var(--HighlightTone1);
  }
  #disabled:hover {
    cursor: not-allowed;
  }
  input::placeholder {
    font-size: 1.5em;
    z-index: 999;
    position: absolute;
  }
</style>
