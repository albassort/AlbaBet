<script>
  let loginRequest = { username: '', password: '', email: '' };
  import InputText from './constituent/InputText.svelte';
  import { cacheData } from '@app/lib/store';
  import { callAPIPost, callAPIGet, login } from '../lib/consts';
  import { user } from '@app/lib/store';
  import A from './constituent/A.svelte';
  import InputBase from './constituent/InputBase.svelte';
  export let popup;
  async function doLogin() {
    login(loginRequest);
  }
</script>

<div id="container">
  <h3>Hey! Welcome Back! Login:</h3>
  <div id="inner">
    <form on:submit={(e) => e.preventDefault()}>
      <InputBase required bind:text={loginRequest.username} placeholder="Username" />
      <InputBase
        required
        autocomplete="email"
        type="email"
        bind:text={loginRequest.email}
        placeholder="Email"
      />
      <InputBase
        required
        bind:text={loginRequest.password}
        type="password"
        placeholder="Password"
      />
      <small id="need-help"><A href="/TOS">Need Help?</A></small>
      <div id="spacer" />
      <div id="button-wrapper">
        <button type="submit" on:click={doLogin}>Login!</button>
      </div>
    </form>
  </div>
</div>

<style>
  #container {
    width: 100vw;
    height: 100%;
    gap: 3px;
    display: flex;
    flex-direction: column;
    padding: 1vw;
    color: var(--TextColor);
    background: var(--BackTone0);
  }
  #inner {
    margin-left: 20vw;
    margin-right: 20vw;
    display: flex;
    justify-content: left;
    flex-direction: column;
  }
  #spacer {
    margin-bottom: 30px;
  }
  #button-wrapper {
    align-items: right;
  }
  button {
    width: 30%;
    float: right;
  }
  #need-help {
    text-decoration: underline;
  }
  a {
    color: black;
  }
  form {
    display: flex;
    flex-direction: column;
    gap: 5px;
  }
</style>
