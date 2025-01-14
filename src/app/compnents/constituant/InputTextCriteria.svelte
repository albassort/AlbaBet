<script>
  export let placeholder;
  export let criteria = {};
  let text = '';
  export let isValid = false;
  export let password = false;
  export let required = false;
  function see(text) {
    let x = 0;
    for (let x = 0; x < criteria.options.length; x++) {
      criteria.options[x].result = criteria.options[x].func(text);
    }
    criteria.valid = criteria.options.every((x) => x.result);
    isValid = criteria.valid;
  }
  $: see(text);

  placeholder += required ? '*' : '';
</script>

<div class="main">
  <div class="input-wrapper">
    <label class={text.length != 0 ? 'label-shown' : ''} for={placeholder}>{placeholder}</label>
    {#if password}
      <input {required} bind:value={text} type="password" name={placeholder} {placeholder} />
    {:else}
      <input {required} bind:value={text} type="text" name={placeholder} {placeholder} />
    {/if}
  </div>
  <div class="criteria-box">
    {#each criteria.options as obj, i}
      <small class={obj.result != 0 ? 'right' : 'wrong'}>{obj.text}</small>
      <br />
    {/each}
  </div>
</div>

<style>
  .input-wrapper {
    display: flex;
    flex-direction: column;
    border: 1px solid black;
    height: 2rem;
    justify-content: center;
    padding-right: 0.5rem;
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
    font-size: 9px;
    margin-left: 0.5rem;
    margin-bottom: 0.1rem;

    height: 30%;
    visibility: visible;
  }

  .input-wrapper input {
    height: 33%;
    all: unset;
    padding-left: 0.5rem;
  }
  .criteria-box {
    display: flexbox;
    gap: 1px;
    line-height: 0.8;
  }
  small {
    font-weight: initial;
    font-style: italic;
    font-size: 9px;
  }
  .wrong {
    color: red;
    transition: color, 250ms;
  }
  .right {
    color: green;
    transition: color, 250ms;
  }
  .main {
    width: 100%;
  }
  .criteria-box * {
    margin-left: 6px;
  }
</style>
