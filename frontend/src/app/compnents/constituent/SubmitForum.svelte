<script>
  import { user } from '@app/lib/store';
  import InputText from './InputText.svelte';
  import { onMount } from 'svelte';
  import InputBase from './InputBase.svelte';
  let selected = true;
  let selectType = 'user';
  export let title = 'This is the title';
  export let categories = [];
  onMount(() => {});
</script>

<div id="forum-container">
  <form>
    {#if $user.set}
      {#if selected}
        {#if selectType == 'email'}
          <InputBase required placeholder="Email" />
        {:else}
          <div>
            <div style="margin:0px" id="info">
              <h3>{title}</h3>
            </div>
          </div>
        {/if}
      {/if}
    {:else}
      <InputText required placeholder="Email"></InputText>
    {/if}
    {#if categories.length != 0}
      <div>
        <label for="category">Category:</label>
        <select id="category" style="width : 100%">
          {#each categories as category}
            <option>{category}</option>
          {/each}
        </select>
      </div>
    {/if}
    <InputBase required placeholder="Contact Email" />
    <InputBase required placeholder="Subject" />
    <div id="body-wrapper">
      <label for="body">Body:</label>
      <textarea required id="body" />
    </div>

    <button type="submit">Submit</button>
  </form>
</div>

<style>
  form {
    display: flex;
    flex-direction: column;
    justify-content: center;
    width: 100%;
    height: 100%;
    gap: 20px;
    margin-bottom: auto;
    color: var(--TextColor);
  }
  #forum-container {
    width: 100%;
    display: flex;
    flex-direction: column;
    gap: 20px;
    background-color: var(--BackTone0);
    padding: 50px;
    justify-content: center;
    align-items: center;
    text-align: center;
    align-content: center;
  }
  #switch {
    display: flex;
    width: 100%;
    justify-content: center;
    gap: 20%;
  }
  #body-wrapper {
    display: flex;
    flex-direction: column;
    height: 50%;
  }
  #body {
    min-height: 30vh;
    background-color: var(--BackTone2);
    color: var(--TextColor);
    vertical-align: top;
    text-align: left;
    border: 1px solid var(--HighlightTone2);
    width: 90%;
  }
  #info {
    display: block;
    width: 100%;
    text-align: center;
    max-width: 100%;
  }
  button {
    width: 100%;
    padding-left: 0px;
    padding-right: 0px;
  }
  :global(#forum-container *) {
    width: 100%;
  }
  #body-wrapper {
    display: flex;
    justify-content: center;
    text-align: center;
    align-items: center;
    gap: 20px;
  }
</style>
