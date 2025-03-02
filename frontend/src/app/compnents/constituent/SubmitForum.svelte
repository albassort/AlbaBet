<script>
  import { user } from '@app/lib/store';
  import InputText from './InputText.svelte';
  import { onMount } from 'svelte';
  let selected = true;
  let selectType = 'user';
  export let categories = ['Choice 1'];
  onMount(() => {});
</script>

<div id="container">
  <form>
    {#if $user.set}
      <div id="switch">
        <button
          on:click={() => {
            selectType = 'user';
          }}>Use User Account</button
        >
        <button
          on:click={() => {
            selectType = 'email';
            selected = true;
          }}>Use Email</button
        >
      </div>

      {#if selected}
        {#if selectType == 'email'}
          <InputText required placeholder="Email"></InputText>
        {:else}
          <div>
            <div id="info">
              <small
                ><b
                  >This communication will be sent to your email associated with your account, if
                  possible. You will also be able to communicate through your profile</b
                >
              </small>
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
    <InputText required placeholder="Subject"></InputText>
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
  #container {
    width: 100%;
    display: flex;
    flex-direction: column;
    gap: 20px;
    background-color: var(--BackTone0);
    padding: 50px;
    justify-content: center;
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
    height: 50%;
    background-color: var(--BackTone2);
    color: var(--TextColor);
    vertical-align: top;
    text-align: left;
    border: 1px solid var(--HighlightTone2);
  }
  #info {
    display: block;
    width: 100%;
    text-align: center;
    max-width: 100%;
  }
</style>
