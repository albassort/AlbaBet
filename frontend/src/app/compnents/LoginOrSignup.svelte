<script>
  import ModalTest from './constituent/ModalTest.svelte';
  import Login from './Login.svelte';
  import SignUp from './SignUp.svelte';

  let showLoginModal = false;
  let showSignupModal = false;
</script>

<ModalTest bind:showModal={showLoginModal}>
  <Login />
</ModalTest>
<ModalTest bind:showModal={showSignupModal}>
  <SignUp />
</ModalTest>
<div id="main">
  <div id="buttons">
    <button
      on:click={() => {
        showLoginModal = true;
      }}>Login</button
    >
    <small style="font-weight: 100;">--or--</small>
    <button
      on:click={() => {
        showSignupModal = true;
      }}>Sign Up</button
    >
  </div>
</div>

<style>
  #main {
    width: fit-content;
    background-color: var(--BackTone0);
    color: var(--TextColor);
    padding: 1vw;
  }
  #buttons {
    display: flex;
    align-content: center;
    justify-content: center;
    vertical-align: center;
  }
  button {
    width: 5vw;
  }
  small {
    margin-top: auto;
    margin-bottom: auto;
    margin-left: 1vw;
    margin-right: 1vw;
  }
</style>
