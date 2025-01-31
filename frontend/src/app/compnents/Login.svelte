<script>
  let loginRequest = { username: '', password: '', email: '' };
  import InputText from './constituent/InputText.svelte';
  import { cacheData } from '@app/lib/store';
  import { callAPIPost, callAPIGet } from '../lib/consts';
  import { user } from '@app/lib/store';
  import A from './constituent/A.svelte';
  export let popup;
  async function doLogin() {
    console.log(loginRequest);
    let result = await callAPIPost('login', loginRequest, popup);
    if (result == null) {
      return;
    }

    let token = result.body.token;
    let newCache = {};
    newCache.set = true;
    newCache.token = token;
    cacheData.set(newCache);
    document.cookie = `auth=${token}; Path=/;`;
    console.log('SET!!!!!!!!!!' + document.cookie);

    let userInfo = await callAPIGet('userinfo', popup, token);
    if (userInfo == null) {
      return;
    }

    newCache.userInfo = userInfo.body;
    console.log(newCache);
    cacheData.set(newCache);
    user.set({ set: true, userInfo: userInfo.body });
  }
</script>

<div id="fields">
  <h3>Hey! Welcome Back! Login:</h3>
  <form on:submit={(e) => e.preventDefault()}>
    <InputText rqeuired bind:text={loginRequest.username} placeholder="Username" />
    <InputText
      required
      autocomplete="email"
      type="email"
      bind:text={loginRequest.email}
      placeholder="Email"
    />
    <InputText required bind:text={loginRequest.password} type="password" placeholder="Password" />
    <small id="need-help"><A href="/TOS">Need Help?</A></small>
    <div id="spacer" />
    <div id="button-wrapper">
      <button type="submit" on:click={doLogin}>Login!</button>
    </div>
  </form>
</div>

<style>
  #fields {
    margin-top: 30px;
    gap: 3px;
    display: flex;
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
</style>
