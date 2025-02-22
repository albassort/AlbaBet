<script>
  export let placeholder;
  export let criteria = {};
  export let text = '';
  export let isValid = false;
  export let password = false;
  export let required = false;
  export let showInvalid = false;
  async function see(text) {
    let before = structuredClone(criteria.valid);
    let x = 0;
    for (let x = 0; x < criteria.options.length; x++) {
      criteria.options[x].result = criteria.options[x].func(text);
    }
    criteria.valid = criteria.options.every((x) => x.result);
    isValid = criteria.valid;
    if (before == true && isValid == false) {
      showInvalid = true;
    }
    if (isValid) {
      showInvalid = false;
      if (criteria['onAllValid'] !== undefined) {
        let isValid = await criteria.onAllValid.func(text);
        if (!isValid) {
          showInvalid = true;
          isValid = false;
          criteria.valid = false;
        } else {
          isValid = true;
        }
      }
    }
  }
  $: see(text);

  placeholder += required ? '*' : '';
</script>

<div class="main">
  <div class="input-wrapper {criteria.valid ? 'valid' : ''}  {showInvalid ? 'invalid' : ''}">
    <label class={text.length != 0 ? 'label-shown' : ''} for={placeholder}>{placeholder}</label>
    {#if password}
      <input
        {...$$restProps}
        {required}
        bind:value={text}
        type="password"
        name={placeholder}
        {placeholder}
      />
    {:else}
      <input
        {...$$restProps}
        {required}
        bind:value={text}
        type="text"
        name={placeholder}
        {placeholder}
      />
    {/if}
  </div>
  <div class="criteria-box">
    {#each criteria.options as obj, i}
      <p3 class={obj.result != 0 ? 'right' : 'wrong'}>{obj.text}</p3>

      <br />
    {/each}
  </div>
</div>

<style>
  .input-wrapper {
    display: flex;
    flex-direction: column;
    border: 1px solid black;
    height: 3rem;
    justify-content: center;
    padding-right: 0.5rem;
    border-radius: 8px;
    background: var(--BackTone1);
    color: white;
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
    margin-left: 0.5rem;
    margin-bottom: 0.3rem;
    height: 30%;
    visibility: visible;
  }
  .input-wrapper input {
    height: 33%;
    all: unset;
    padding-left: 0.5rem;
    font-size: 19px;
  }
  .criteria-box {
    margin-top: 15px;
    display: flex;
    flex-direction: column;
    gap: 3px;
    line-height: 0.8;
    display: none;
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

  .input-wrapper.valid {
    border: 2px solid green;
  }
  .input-wrapper.invalid {
    border: 2px solid red;
  }
</style>
